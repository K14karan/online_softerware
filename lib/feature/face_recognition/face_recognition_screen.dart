import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:online_exam/feature/printer/printing_screen.dart';

import 'widget/face_detector_widget.dart';
import 'widget/face_painter.dart';

import '../printer/paper_submission_screen.dart';

class FaceRecognitionScreen extends StatefulWidget {
  final bool isSubmitting;

  const FaceRecognitionScreen({super.key, this.isSubmitting = false});

  @override
  State<FaceRecognitionScreen> createState() => _FaceRecognitionScreenState();
}

class _FaceRecognitionScreenState extends State<FaceRecognitionScreen>
    with SingleTickerProviderStateMixin {
  bool _scanning = true; // Auto-start camera
  bool _matched = false;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  // Checklist states
  bool _faceDetected = false;
  bool _livenessCheck = false;
  bool _identityMatch = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _pulseAnim = Tween<double>(begin: 1.0, end: 1.06).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  void _processFaces(List<Face> faces) {
    if (!_scanning || _matched || faces.isEmpty) return;

    final face = faces.first;

    if (!_faceDetected) {
      setState(() => _faceDetected = true);
    }

    // Simple liveness check: eyes open or smiling
    bool isSmiling = face.smilingProbability != null && face.smilingProbability! > 0.6;
    bool eyesOpen = (face.leftEyeOpenProbability != null && face.leftEyeOpenProbability! > 0.6) || 
                    (face.rightEyeOpenProbability != null && face.rightEyeOpenProbability! > 0.6);

    if (_faceDetected && !_livenessCheck && (isSmiling || eyesOpen)) {
       setState(() => _livenessCheck = true);
    }

    // Mock identity match after liveness is true
    if (_livenessCheck && !_identityMatch) {
      setState(() {
        _identityMatch = true;
        _matched = true;
      });
      _pulseController.stop();

      Future.delayed(const Duration(milliseconds: 1200), () {
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => widget.isSubmitting
                ? const PaperSubmissionScreen()
                : const PrintingScreen(),
          ),
        );
      });
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff081B3B),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 70.w, vertical: 25.h),
          child: Column(
            children: [
              SizedBox(height: 20.h),

              // ── Title ──
              Text(
                'Face Recognition',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 100.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),

              SizedBox(height: 8.h),

              Text(
                'Look directly at the camera',
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 70.sp,
                ),
              ),

              SizedBox(height: 35.h),

              // ── Camera Card ──
              _CameraCard(
                scanning: _scanning,
                matched: _matched,
                pulseAnim: _pulseAnim,
                onFacesDetected: _processFaces,
              ),

              SizedBox(height: 22.h),

              // ── Checklist ──
              _ChecklistCard(
                faceDetected: _faceDetected,
                livenessCheck: _livenessCheck,
                identityMatch: _identityMatch,
              ),

              SizedBox(height: 18.h),

              // ── Tip Card ──
              _TipCard(),

              SizedBox(height: 28.h),

              // ── Button (Removed for auto-start) ──

              if (_matched)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(vertical: 16.h),
                  decoration: BoxDecoration(
                    color: const Color(0xff0F2A1A),
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(color: const Color(0xff22C55E)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle_outline,
                          color: const Color(0xff22C55E), size: 60.sp),
                      SizedBox(width: 10.w),
                      Text(
                        'Face matched successfully!',
                        style: TextStyle(
                          color: const Color(0xff22C55E),
                          fontSize: 72.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

              SizedBox(height: 20.h),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// Camera Card
// ─────────────────────────────────────────
class _CameraCard extends StatefulWidget {
  final bool scanning;
  final bool matched;
  final Animation<double> pulseAnim;
  final Function(List<Face> faces) onFacesDetected;

  const _CameraCard({
    required this.scanning,
    required this.matched,
    required this.pulseAnim,
    required this.onFacesDetected,
  });

  @override
  State<_CameraCard> createState() => _CameraCardState();
}

class _CameraCardState extends State<_CameraCard> {
  List<Face> _faces = [];
  Size? _imageSize;
  InputImageRotation? _rotation;

  @override
  Widget build(BuildContext context) {
    final borderColor = widget.matched
        ? const Color(0xff22C55E)
        : widget.scanning
            ? const Color(0xff2F6BFF)
            : Colors.white24;

    final bgColor = widget.matched
        ? const Color(0xff0F2A1A)
        : const Color(0xff2A3F61);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(50.w),
      decoration: BoxDecoration(
        color: const Color(0xff1A2A45),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        children: [
          // Face oval area
          AnimatedBuilder(
            animation: widget.pulseAnim,
            builder: (context, child) {
              return Transform.scale(
                scale: widget.scanning && !widget.matched ? widget.pulseAnim.value : 1.0,
                child: child,
              );
            },
            child: Container(
              width: double.infinity,
              height: 400.h,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(56.r),
                border: Border.all(color: borderColor, width: 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(54.r),
                child: widget.matched
                    ? Center(
                        child: Icon(Icons.check_circle_outline,
                            color: const Color(0xff22C55E), size: 300.sp))
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          if (widget.scanning)
                            FaceDetectorWidget(
                              onFacesDetected: (faces, imageSize, rotation) {
                                if (!mounted) return;
                                setState(() {
                                  _faces = faces;
                                  _imageSize = imageSize;
                                  _rotation = rotation;
                                });
                                widget.onFacesDetected(faces);
                              },
                              customOverlay: (controller) {
                                if (_imageSize == null || _faces.isEmpty || _rotation == null) {
                                  return const SizedBox.shrink();
                                }
                                return CustomPaint(
                                  painter: FacePainter(
                                    _faces,
                                    _imageSize!,
                                    _rotation!,
                                    controller.description.lensDirection,
                                  ),
                                );
                              },
                            )
                          else
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Oval face guide
                                Container(
                                  width: 200.w,
                                  height: 280.w,
                                  decoration: BoxDecoration(
                                    border: Border.all(color: Colors.white38, width: 1.5),
                                    borderRadius: BorderRadius.circular(120.r),
                                  ),
                                  child: Center(
                                    child: Icon(
                                      Icons.camera_alt_outlined,
                                      color: Colors.white38,
                                      size: 120.sp,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
              ),
            ),
          ),

          SizedBox(height: 18.h),

          Text(
            widget.matched
                ? 'Face matched successfully!'
                : 'Center your face in the oval guide',
            style: TextStyle(
              color: widget.matched ? const Color(0xff22C55E) : Colors.white54,
              fontSize: 65.sp,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// Checklist Card
// ─────────────────────────────────────────
class _ChecklistCard extends StatelessWidget {
  final bool faceDetected;
  final bool livenessCheck;
  final bool identityMatch;

  const _ChecklistCard({
    required this.faceDetected,
    required this.livenessCheck,
    required this.identityMatch,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: const Color(0xff1A2A45),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'VERIFICATION  CHECKLIST',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 58.sp,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
          SizedBox(height: 14.h),
          _CheckItem(label: 'Face Detected', done: faceDetected),
          SizedBox(height: 10.h),
          _CheckItem(label: 'Liveness Check', done: livenessCheck),
          SizedBox(height: 10.h),
          _CheckItem(label: 'Identity Match', done: identityMatch),
        ],
      ),
    );
  }
}

class _CheckItem extends StatelessWidget {
  final String label;
  final bool done;

  const _CheckItem({required this.label, required this.done});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      child: Row(
        key: ValueKey(done),
        children: [
          Icon(
            done ? Icons.check_circle : Icons.radio_button_unchecked,
            color: done ? const Color(0xff22C55E) : Colors.white38,
            size: 55.sp,
          ),
          SizedBox(width: 10.w),
          Text(
            label,
            style: TextStyle(
              color: done ? const Color(0xff22C55E) : Colors.white60,
              fontSize: 65.sp,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// Tip Card
// ─────────────────────────────────────────
class _TipCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: const Color(0xff1A2A45),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.visibility_outlined,
              color: Colors.white38, size: 55.sp),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              'Ensure good lighting and remove glasses or face\ncoverings before scanning',
              style: TextStyle(
                color: Colors.white54,
                fontSize: 58.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
