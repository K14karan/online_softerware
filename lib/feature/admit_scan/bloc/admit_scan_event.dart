import 'package:equatable/equatable.dart';

abstract class AdmitScanEvent extends Equatable {
  const AdmitScanEvent();

  @override
  List<Object?> get props => [];
}

/// Camera initialize
class InitializeScanner extends AdmitScanEvent {}

/// QR detect hua
class QRScanned extends AdmitScanEvent {
  final String qrCode;

  const QRScanned(this.qrCode);

  @override
  List<Object?> get props => [qrCode];
}

/// Dobara scanner start
class RestartScanner extends AdmitScanEvent {}

/// Flash ON/OFF
class ToggleFlash extends AdmitScanEvent {}

/// Front / Back Camera
class FlipCamera extends AdmitScanEvent {}