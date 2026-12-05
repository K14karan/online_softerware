import 'package:equatable/equatable.dart';

abstract class QrCodeEvent extends Equatable {
  const QrCodeEvent();

  @override
  List<Object?> get props => [];
}

class CheckDeviceEvent extends QrCodeEvent {}

class DeviceStatusChangedEvent extends QrCodeEvent {
  final bool isConnected;

  const DeviceStatusChangedEvent(this.isConnected);

  @override
  List<Object?> get props => [isConnected];
}

class QrDetectedEvent extends QrCodeEvent {
  final String qrData;

  const QrDetectedEvent(this.qrData);

  @override
  List<Object?> get props => [qrData];
}

class ResetScanEvent extends QrCodeEvent {}
