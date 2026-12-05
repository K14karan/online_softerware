import 'dart:math';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'coordinates_translator.dart';

class FacePainter extends CustomPainter {
  final List<Face> faces;
  final Size imageSize;
  final InputImageRotation rotation;
  final CameraLensDirection cameraLensDirection;

  FacePainter(
    this.faces,
    this.imageSize,
    this.rotation,
    this.cameraLensDirection,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint1 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = Colors.red;

    final Paint paint2 = Paint()
      ..style = PaintingStyle.fill
      ..strokeWidth = 2.0
      ..color = Colors.green;

    final Paint paint3 = Paint()
      ..style = PaintingStyle.fill
      ..strokeWidth = 2.0
      ..color = Colors.blue;

    for (final Face face in faces) {
      final left = translateX(
        face.boundingBox.left,
        size,
        imageSize,
        rotation,
        cameraLensDirection,
      );
      final top = translateY(
        face.boundingBox.top,
        size,
        imageSize,
        rotation,
        cameraLensDirection,
      );
      final right = translateX(
        face.boundingBox.right,
        size,
        imageSize,
        rotation,
        cameraLensDirection,
      );
      final bottom = translateY(
        face.boundingBox.bottom,
        size,
        imageSize,
        rotation,
        cameraLensDirection,
      );

      // Draw bounding box
      canvas.drawRect(
        Rect.fromLTRB(left, top, right, bottom),
        paint1,
      );

      // Draw Contours
      void paintContour(FaceContourType type) {
        final contour = face.contours[type];
        if (contour?.points != null) {
          for (final Point point in contour!.points) {
            canvas.drawCircle(
              Offset(
                translateX(
                  point.x.toDouble(),
                  size,
                  imageSize,
                  rotation,
                  cameraLensDirection,
                ),
                translateY(
                  point.y.toDouble(),
                  size,
                  imageSize,
                  rotation,
                  cameraLensDirection,
                ),
              ),
              1.5,
              paint2,
            );
          }
        }
      }

      paintContour(FaceContourType.face);
      paintContour(FaceContourType.leftEyebrowTop);
      paintContour(FaceContourType.leftEyebrowBottom);
      paintContour(FaceContourType.rightEyebrowTop);
      paintContour(FaceContourType.rightEyebrowBottom);
      paintContour(FaceContourType.leftEye);
      paintContour(FaceContourType.rightEye);
      paintContour(FaceContourType.upperLipTop);
      paintContour(FaceContourType.upperLipBottom);
      paintContour(FaceContourType.lowerLipTop);
      paintContour(FaceContourType.lowerLipBottom);
      paintContour(FaceContourType.noseBridge);
      paintContour(FaceContourType.noseBottom);
      paintContour(FaceContourType.leftCheek);
      paintContour(FaceContourType.rightCheek);

      // Draw Landmarks
      void paintLandmark(FaceLandmarkType type) {
        final landmark = face.landmarks[type];
        if (landmark?.position != null) {
          canvas.drawCircle(
            Offset(
              translateX(
                landmark!.position.x.toDouble(),
                size,
                imageSize,
                rotation,
                cameraLensDirection,
              ),
              translateY(
                landmark.position.y.toDouble(),
                size,
                imageSize,
                rotation,
                cameraLensDirection,
              ),
            ),
            3,
            paint3,
          );
        }
      }

      paintLandmark(FaceLandmarkType.leftEye);
      paintLandmark(FaceLandmarkType.rightEye);
      paintLandmark(FaceLandmarkType.bottomMouth);
      paintLandmark(FaceLandmarkType.rightMouth);
      paintLandmark(FaceLandmarkType.leftMouth);
      paintLandmark(FaceLandmarkType.noseBase);
      paintLandmark(FaceLandmarkType.leftCheek);
      paintLandmark(FaceLandmarkType.rightCheek);
      paintLandmark(FaceLandmarkType.leftEar);
      paintLandmark(FaceLandmarkType.rightEar);

      // Draw Text for classification
      final TextPainter textPainter = TextPainter(
        textDirection: TextDirection.ltr,
      );
      
      String text = '';
      if (face.trackingId != null) {
        text += 'ID: ${face.trackingId}\n';
      }
      if (face.smilingProbability != null) {
        text += 'Smile: ${(face.smilingProbability! * 100).toStringAsFixed(1)}%\n';
      }
      if (face.leftEyeOpenProbability != null) {
        text += 'L Eye: ${(face.leftEyeOpenProbability! * 100).toStringAsFixed(1)}%\n';
      }
      if (face.rightEyeOpenProbability != null) {
        text += 'R Eye: ${(face.rightEyeOpenProbability! * 100).toStringAsFixed(1)}%\n';
      }
      if (face.headEulerAngleY != null) {
        text += 'Turn (Y): ${face.headEulerAngleY!.toStringAsFixed(1)}°\n';
      }
      if (face.headEulerAngleZ != null) {
        text += 'Tilt (Z): ${face.headEulerAngleZ!.toStringAsFixed(1)}°\n';
      }

      if (text.isNotEmpty) {
        textPainter.text = TextSpan(
          text: text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14.0,
            backgroundColor: Colors.black54,
            fontWeight: FontWeight.bold,
          ),
        );
        textPainter.layout();
        textPainter.paint(
          canvas,
          Offset(left, top - textPainter.height - 5),
        );
      }
    }
  }

  @override
  bool shouldRepaint(FacePainter oldDelegate) {
    return oldDelegate.imageSize != imageSize ||
        oldDelegate.faces != faces ||
        oldDelegate.rotation != rotation ||
        oldDelegate.cameraLensDirection != cameraLensDirection;
  }
}
