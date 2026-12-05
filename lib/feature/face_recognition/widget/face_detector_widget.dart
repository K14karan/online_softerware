import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceDetectorWidget extends StatefulWidget {
  final Function(List<Face> faces, Size imageSize, InputImageRotation rotation) onFacesDetected;
  final Widget Function(CameraController controller)? customOverlay;
  final bool enableContours;
  final bool enableClassification;
  final bool enableLandmarks;
  final bool enableTracking;
  final int? quarterTurns;

  const FaceDetectorWidget({
    super.key,
    required this.onFacesDetected,
    this.customOverlay,
    this.enableContours = true,
    this.enableClassification = true,
    this.enableLandmarks = true,
    this.enableTracking = true,
    this.quarterTurns,
  });

  static const Map<DeviceOrientation, int> _orientations = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  @override
  State<FaceDetectorWidget> createState() => _FaceDetectorWidgetState();
}

class _FaceDetectorWidgetState extends State<FaceDetectorWidget> {
  CameraController? _cameraController;
  int _cameraIndex = -1;
  List<CameraDescription> _cameras = [];
  bool _isBusy = false;
  String? _cameraError;
  late FaceDetector _faceDetector;
  bool _isTablet = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isTablet = MediaQuery.of(context).size.shortestSide >= 600;
  }

  @override
  void initState() {
    super.initState();
    _faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        enableContours: widget.enableContours,
        enableClassification: widget.enableClassification,
        enableLandmarks: widget.enableLandmarks,
        enableTracking: widget.enableTracking,
        performanceMode: FaceDetectorMode.accurate,
      ),
    );
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) {
          setState(() {
            _cameraError = "No camera hardware detected on this device.";
          });
        }
        return;
      }
      _cameras = cameras;

      // Priority 1: Open Front Camera by default (Best for Tablet / Kiosk)
      _cameraIndex = -1;
      for (var i = 0; i < cameras.length; i++) {
        if (cameras[i].lensDirection == CameraLensDirection.front) {
          _cameraIndex = i;
          debugPrint("Selected Front Camera: ${cameras[i].name} at index $i");
          break;
        }
      }

      // Priority 2: If no front camera, check external or first available
      if (_cameraIndex == -1) {
        _cameraIndex = 0;
      }

      await _startCameraWithIndex(_cameraIndex);
    } catch (e) {
      debugPrint("Camera initialization error: $e");
      if (mounted) {
        setState(() {
          _cameraError = e.toString();
        });
      }
    }
  }

  Future<void> _startCameraWithIndex(int index) async {
    if (_cameras.isEmpty) return;
    _cameraIndex = index;

    final oldController = _cameraController;
    _cameraController = null;
    if (oldController != null) {
      try {
        await oldController.stopImageStream();
      } catch (_) {}
      await oldController.dispose();
    }

    final newController = CameraController(
      _cameras[_cameraIndex],
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid
          ? ImageFormatGroup.nv21
          : ImageFormatGroup.bgra8888,
    );

    try {
      await newController.initialize();
      if (!mounted) {
        await newController.dispose();
        return;
      }
      _cameraController = newController;
      _cameraController?.startImageStream(_processCameraImage);
      setState(() {});
    } catch (e) {
      debugPrint("Camera start error: $e");
      if (mounted) {
        setState(() {
          _cameraError = e.toString();
        });
      }
    }
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isBusy) return;
    _isBusy = true;

    final inputImage = _inputImageFromCameraImage(image);
    if (inputImage == null) {
      _isBusy = false;
      return;
    }

    try {
      final faces = await _faceDetector.processImage(inputImage);
      final size = Size(image.width.toDouble(), image.height.toDouble());
      final rotation = inputImage.metadata?.rotation ?? InputImageRotation.rotation0deg;
      widget.onFacesDetected(faces, size, rotation);
    } catch (e) {
      debugPrint("Error detecting faces: $e");
    } finally {
      if (mounted) {
        _isBusy = false;
      }
    }
  }

  InputImage? _inputImageFromCameraImage(CameraImage image) {
    if (_cameraController == null) return null;
    final camera = _cameraController!.description;
    final sensorOrientation = camera.sensorOrientation;
    
    InputImageRotation? rotation;
    if (Platform.isIOS) {
      rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
    } else if (Platform.isAndroid) {
      int rotationCompensation;
      if (camera.lensDirection == CameraLensDirection.external) {
        // Logitech USB camera held vertically on tablet matches 270 deg (quarterTurns: 3)
        rotationCompensation = (sensorOrientation + 270) % 360;
      } else if (camera.lensDirection == CameraLensDirection.front) {
        if (_isTablet) {
          rotationCompensation = (sensorOrientation + 270) % 360;
        } else {
          final deviceComp =
              FaceDetectorWidget._orientations[_cameraController!.value.deviceOrientation] ?? 0;
          rotationCompensation = (sensorOrientation + deviceComp) % 360;
        }
      } else {
        final deviceComp =
            FaceDetectorWidget._orientations[_cameraController!.value.deviceOrientation] ?? 0;
        rotationCompensation = (sensorOrientation - deviceComp + 360) % 360;
      }
      rotation = InputImageRotationValue.fromRawValue(rotationCompensation);
    }
    
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    
    if (format == null ||
        (Platform.isAndroid && format != InputImageFormat.nv21) ||
        (Platform.isIOS && format != InputImageFormat.bgra8888)) {
      return null;
    }

    if (image.planes.isEmpty) return null;
    
    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    final Size imageSize = Size(image.width.toDouble(), image.height.toDouble());
    
    final InputImageMetadata inputImageMetadata = InputImageMetadata(
      size: imageSize,
      rotation: rotation,
      format: format,
      bytesPerRow: image.planes[0].bytesPerRow,
    );

    return InputImage.fromBytes(bytes: bytes, metadata: inputImageMetadata);
  }



  @override
  void dispose() {
    _cameraController?.stopImageStream();
    _cameraController?.dispose();
    _faceDetector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_cameraError != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xffEF4444).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.usb_off_rounded,
                  color: Color(0xffEF4444),
                  size: 42,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _cameraError!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _cameraError = null;
                    _cameraController = null;
                  });
                  _initializeCamera();
                },
                icon: const Icon(Icons.refresh, color: Colors.white, size: 18),
                label: const Text(
                  "Retry / Detect Logitech",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff2563EB),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              if (_cameras.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  "Ya neeche kisi camera ko click karke test karein:",
                  style: TextStyle(color: Colors.white60, fontSize: 11),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: _cameras.asMap().entries.map((entry) {
                    return OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _cameraError = null;
                        });
                        _startCameraWithIndex(entry.key);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xff00F2FE),
                        side: const BorderSide(color: Color(0xff00F2FE), width: 1),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        "Test Cam ${entry.key} (${entry.value.lensDirection.name})",
                        style: const TextStyle(fontSize: 11),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
      );
    }

    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return const Center(child: CircularProgressIndicator(color: Colors.white));
    }

    final int effectiveTurns = widget.quarterTurns ?? (_isTablet ? 3 : 0);

    return RotatedBox(
      quarterTurns: effectiveTurns,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CameraPreview(_cameraController!),
          if (widget.customOverlay != null)
            widget.customOverlay!(_cameraController!),
        ],
      ),
    );
  }
}
