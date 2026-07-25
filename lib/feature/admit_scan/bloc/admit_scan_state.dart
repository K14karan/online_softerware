import 'package:equatable/equatable.dart';
import '../data/model/candidate_model.dart';

abstract class AdmitScanState extends Equatable {
  const AdmitScanState();

  @override
  List<Object?> get props => [];
}

/// Initial State
class AdmitScanInitial extends AdmitScanState {}

/// Camera Ready
class ScannerReady extends AdmitScanState {}

/// Loading while verifying QR
class AdmitScanLoading extends AdmitScanState {}

/// QR Verified Successfully
class AdmitScanSuccess extends AdmitScanState {
  final CandidateModel candidate;

  const AdmitScanSuccess(this.candidate);

  @override
  List<Object?> get props => [candidate];
}

/// API Failed / Invalid QR
class AdmitScanFailure extends AdmitScanState {
  final String message;

  const AdmitScanFailure(this.message);

  @override
  List<Object?> get props => [message];
}

/// Scanner Restart
class ScannerRestarted extends AdmitScanState {}

/// Flash Status
class FlashStateChanged extends AdmitScanState {
  final bool isFlashOn;

  const FlashStateChanged(this.isFlashOn);

  @override
  List<Object?> get props => [isFlashOn];
}

/// Camera Flip
class CameraFlipped extends AdmitScanState {}