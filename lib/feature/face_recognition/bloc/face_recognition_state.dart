import 'dart:ui';
import 'package:equatable/equatable.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

abstract class FaceRecognitionState extends Equatable {
  final bool faceDetected;
  final bool livenessCheck;
  final bool identityMatch;
  final String statusMessage;
  final double matchScore;
  final double scanProgress;
  final List<Face> faces;
  final Size? imageSize;
  final InputImageRotation? rotation;

  const FaceRecognitionState({
    this.faceDetected = false,
    this.livenessCheck = false,
    this.identityMatch = false,
    this.statusMessage = "Position your face inside the oval frame",
    this.matchScore = 0.0,
    this.scanProgress = 0.0,
    this.faces = const [],
    this.imageSize,
    this.rotation,
  });

  @override
  List<Object?> get props => [
        faceDetected,
        livenessCheck,
        identityMatch,
        statusMessage,
        matchScore,
        scanProgress,
        faces,
        imageSize,
        rotation,
      ];
}

class FaceRecognitionInitial extends FaceRecognitionState {}

class FaceRecognitionScanning extends FaceRecognitionState {
  const FaceRecognitionScanning({
    super.faceDetected,
    super.livenessCheck,
    super.identityMatch,
    super.statusMessage = "Position your face inside the oval frame",
    super.matchScore = 0.0,
    super.scanProgress = 0.0,
    super.faces,
    super.imageSize,
    super.rotation,
  });
}

class FaceRecognitionSuccess extends FaceRecognitionState {
  final String candidateName;

  const FaceRecognitionSuccess({
    required this.candidateName,
    required super.matchScore,
    required super.faces,
  }) : super(
          faceDetected: true,
          livenessCheck: true,
          identityMatch: true,
          statusMessage: "Face Recognition Authentication Successful",
          scanProgress: 1.0,
        );

  @override
  List<Object?> get props => [candidateName, ...super.props];
}

class FaceRecognitionFailure extends FaceRecognitionState {
  final String error;

  const FaceRecognitionFailure({
    required this.error,
    super.faces,
    super.imageSize,
    super.rotation,
  }) : super(
          faceDetected: true,
          livenessCheck: true,
          identityMatch: false,
          statusMessage: error,
          scanProgress: 1.0,
        );

  @override
  List<Object?> get props => [error, ...super.props];
}
