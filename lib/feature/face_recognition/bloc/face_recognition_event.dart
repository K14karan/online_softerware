import 'dart:ui';
import 'package:equatable/equatable.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

abstract class FaceRecognitionEvent extends Equatable {
  const FaceRecognitionEvent();

  @override
  List<Object?> get props => [];
}

class StartFaceScanEvent extends FaceRecognitionEvent {
  final String? registeredCandidateName;

  const StartFaceScanEvent({this.registeredCandidateName});

  @override
  List<Object?> get props => [registeredCandidateName];
}

class FacesDetectedEvent extends FaceRecognitionEvent {
  final List<Face> faces;
  final Size imageSize;
  final InputImageRotation rotation;

  const FacesDetectedEvent({
    required this.faces,
    required this.imageSize,
    required this.rotation,
  });

  @override
  List<Object?> get props => [faces, imageSize, rotation];
}

class RetryFaceScanEvent extends FaceRecognitionEvent {}
