import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/candidate_face_verifier.dart';
import 'face_recognition_event.dart';
import 'face_recognition_state.dart';

class FaceRecognitionBloc
    extends Bloc<FaceRecognitionEvent, FaceRecognitionState> {
  final CandidateFaceVerifier _verifier = CandidateFaceVerifier();
  bool _isFinished = false;

  FaceRecognitionBloc() : super(FaceRecognitionInitial()) {
    on<StartFaceScanEvent>(_onStartScan);
    on<FacesDetectedEvent>(_onFacesDetected);
    on<RetryFaceScanEvent>(_onRetryScan);
  }

  void _onStartScan(
    StartFaceScanEvent event,
    Emitter<FaceRecognitionState> emit,
  ) {
    _isFinished = false;
    _verifier.reset();
    emit(const FaceRecognitionScanning(
      statusMessage: "Center your face in the oval guide",
    ));
  }

  void _onFacesDetected(
    FacesDetectedEvent event,
    Emitter<FaceRecognitionState> emit,
  ) {
    if (_isFinished) return;

    final faces = event.faces;
    if (faces.isEmpty) {
      _verifier.reset();
      emit(FaceRecognitionScanning(
        faceDetected: false,
        livenessCheck: false,
        identityMatch: false,
        statusMessage: "No face detected. Position yourself in front of camera",
        scanProgress: 0.0,
        faces: const [],
        imageSize: event.imageSize,
        rotation: event.rotation,
      ));
      return;
    }

    final face = faces.first;
    final result = _verifier.verifyFace(face);

    if (result.isSuccess && !_isFinished) {
      _isFinished = true;
      emit(FaceRecognitionSuccess(
        candidateName: "Candidate Verified",
        matchScore: result.matchScore,
        faces: faces,
      ));
    } else if (result.statusMessage.contains("Mismatch") && !_isFinished) {
      emit(FaceRecognitionFailure(
        error: result.statusMessage,
        faces: faces,
        imageSize: event.imageSize,
        rotation: event.rotation,
      ));
    } else {
      emit(FaceRecognitionScanning(
        faceDetected: result.isFaceDetected,
        livenessCheck: result.isLivenessPassed,
        identityMatch: result.isIdentityMatched,
        statusMessage: result.statusMessage,
        matchScore: result.matchScore,
        scanProgress: result.progress,
        faces: faces,
        imageSize: event.imageSize,
        rotation: event.rotation,
      ));
    }
  }

  void _onRetryScan(
    RetryFaceScanEvent event,
    Emitter<FaceRecognitionState> emit,
  ) {
    _isFinished = false;
    _verifier.reset();
    emit(const FaceRecognitionScanning(
      statusMessage: "Center your face in the oval guide",
    ));
  }
}
