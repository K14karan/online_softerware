import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/usb_scanner_service.dart';
import 'qr_code_event.dart';
import 'qr_code_state.dart';

class QrCodeBloc extends Bloc<QrCodeEvent, QrCodeState> {
  Timer? _deviceCheckTimer;

  QrCodeBloc() : super(QrCodeInitialState()) {
    on<CheckDeviceEvent>(_onCheckDevice);
    on<DeviceStatusChangedEvent>(_onDeviceStatusChanged);
    on<QrDetectedEvent>(_onQrDetected);
    on<ResetScanEvent>(_onResetScan);
  }

  Future<void> _onCheckDevice(
    CheckDeviceEvent event,
    Emitter<QrCodeState> emit,
  ) async {
    // Check USB device immediately
    final isConnected = await UsbScannerService.isUsbDeviceConnected();
    emit(ScannerReadyState(isDeviceConnected: isConnected));

    // Start periodic device check every 2 seconds
    _deviceCheckTimer?.cancel();
    _deviceCheckTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) async {
        try {
          final connected = await UsbScannerService.isUsbDeviceConnected();
          add(DeviceStatusChangedEvent(connected));
        } catch (e) {
          debugPrint("USB check error: $e");
        }
      },
    );
  }

  void _onDeviceStatusChanged(
    DeviceStatusChangedEvent event,
    Emitter<QrCodeState> emit,
  ) {
    // Only emit if status actually changed
    if (state is ScannerReadyState) {
      final currentState = state as ScannerReadyState;
      if (currentState.isDeviceConnected != event.isConnected) {
        emit(ScannerReadyState(isDeviceConnected: event.isConnected));
      }
    } else if (state is QrCodeInitialState) {
      emit(ScannerReadyState(isDeviceConnected: event.isConnected));
    }
  }

  void _onQrDetected(
    QrDetectedEvent event,
    Emitter<QrCodeState> emit,
  ) {
    if (event.qrData.trim().isNotEmpty) {
      emit(QrCodeDetectedState(event.qrData.trim()));
    }
  }

  void _onResetScan(
    ResetScanEvent event,
    Emitter<QrCodeState> emit,
  ) async {
    final isConnected = await UsbScannerService.isUsbDeviceConnected();
    emit(ScannerReadyState(isDeviceConnected: isConnected));
  }

  @override
  Future<void> close() {
    _deviceCheckTimer?.cancel();
    return super.close();
  }
}
