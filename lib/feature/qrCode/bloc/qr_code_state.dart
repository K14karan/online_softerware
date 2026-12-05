import 'package:equatable/equatable.dart';

abstract class QrCodeState extends Equatable {
  const QrCodeState();

  @override
  List<Object?> get props => [];
}

class QrCodeInitialState extends QrCodeState {}

class ScannerReadyState extends QrCodeState {
  final bool isDeviceConnected;

  const ScannerReadyState({this.isDeviceConnected = true});

  @override
  List<Object?> get props => [isDeviceConnected];
}

class QrCodeDetectedState extends QrCodeState {
  final String qrData;

  const QrCodeDetectedState(this.qrData);

  @override
  List<Object?> get props => [qrData];
}

class QrCodeErrorState extends QrCodeState {
  final String message;

  const QrCodeErrorState(this.message);

  @override
  List<Object?> get props => [message];
}
