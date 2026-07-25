import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/repository/admit_scan_repo.dart';
import 'admit_scan_event.dart';
import 'admit_scan_state.dart';

class AdmitScanBloc extends Bloc<AdmitScanEvent, AdmitScanState> {
  final AdmitScanRepository repository;

  bool isScanned = false;
  bool isFlashOn = false;

  AdmitScanBloc({
    required this.repository,
  }) : super(AdmitScanInitial()) {

    on<InitializeScanner>(_initializeScanner);

    on<QRScanned>(_onQRScanned);

    on<RestartScanner>(_restartScanner);

    on<ToggleFlash>(_toggleFlash);

    on<FlipCamera>(_flipCamera);
  }

  Future<void> _initializeScanner(
      InitializeScanner event,
      Emitter<AdmitScanState> emit,
      ) async {
    emit(ScannerReady());
  }

  Future<void> _onQRScanned(
      QRScanned event,
      Emitter<AdmitScanState> emit,
      ) async {

    if (isScanned) return;

    isScanned = true;

    emit(AdmitScanLoading());

    try {

      final candidate =
      await repository.verifyQRCode(event.qrCode);

      emit(
        AdmitScanSuccess(candidate),
      );

    } catch (e) {

      emit(
        AdmitScanFailure(
          e.toString(),
        ),
      );
    }
  }

  Future<void> _restartScanner(
      RestartScanner event,
      Emitter<AdmitScanState> emit,
      ) async {

    isScanned = false;

    emit(
      ScannerRestarted(),
    );

    emit(
      ScannerReady(),
    );
  }

  Future<void> _toggleFlash(
      ToggleFlash event,
      Emitter<AdmitScanState> emit,
      ) async {

    isFlashOn = !isFlashOn;

    emit(
      FlashStateChanged(
        isFlashOn,
      ),
    );
  }

  Future<void> _flipCamera(
      FlipCamera event,
      Emitter<AdmitScanState> emit,
      ) async {

    emit(
      CameraFlipped(),
    );
  }
}