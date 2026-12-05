import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../core/services/voice_service.dart';
import '../../admitCard/candidate_details.dart';
import '../widget/scan_header.dart';
import '../bloc/qr_code_bloc.dart';
import '../bloc/qr_code_event.dart';
import '../bloc/qr_code_state.dart';

class QrCodeScreen extends StatelessWidget {
  final bool isSubmitting;

  /// Exam mode chosen on ExamModePage: 'online', 'offline' or 'hybrid'.
  final String examType;

  const QrCodeScreen({
    super.key,
    this.isSubmitting = false,
    this.examType = 'offline',
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider<QrCodeBloc>(
      create: (context) => QrCodeBloc()..add(CheckDeviceEvent()),
      child: ScannerView(isSubmitting: isSubmitting, examType: examType),
    );
  }
}

class ScannerView extends StatefulWidget {
  final bool isSubmitting;
  final String examType;

  const ScannerView({
    super.key,
    this.isSubmitting = false,
    this.examType = 'offline',
  });

  @override
  State<ScannerView> createState() => _ScannerViewState();
}

class _ScannerViewState extends State<ScannerView>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;
  late AnimationController _progressController;

  late bool _isSubmittingMode;
  String? _lastScannedData;
  String? _pendingQrData;
  bool _isNavigating = false;
  bool _isScanningProgress = false;

  // Buffer to accumulate HID scanner keystrokes
  final StringBuffer _scanBuffer = StringBuffer();
  DateTime _lastKeyTime = DateTime.now();
  Timer? _scanDebounceTimer;
  bool _isScanningActive = true;
  bool _isVoiceLoopRunning = false;

  @override
  void initState() {
    super.initState();
    _isSubmittingMode = widget.isSubmitting;
    _startVoiceLoop();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _pulseAnim = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _progressController.addListener(() {
      setState(() {});
    });

    _progressController.addStatusListener((status) async {
      if (status == AnimationStatus.completed) {
        final String qrData = (_pendingQrData ?? _scanBuffer.toString()).trim();

        if (qrData.isNotEmpty && mounted && !_isNavigating) {
          _isNavigating = true;
          _isScanningActive = false;
          _pendingQrData = null;
          _lastScannedData = qrData;
          VoiceService.instance.stop(owner: this);

          if (kDebugMode) {
            print("Navigating with QR Code: $qrData (Submitting: $_isSubmittingMode, Exam type: ${widget.examType})");
          }

          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CandidateDetailsScreen(
                qrData: qrData,
                isSubmitting: _isSubmittingMode,
              ),
            ),
          );

          _scanBuffer.clear();
          _isNavigating = false;
          _isScanningProgress = false;
          _progressController.reset();

          if (mounted) {
            context.read<QrCodeBloc>().add(ResetScanEvent());
            _isScanningActive = true;
            _startVoiceLoop();
          }
        } else {
          _isScanningProgress = false;
          _progressController.reset();
          if (mounted) {
            _isScanningActive = true;
            _startVoiceLoop();
          }
        }
      }
    });

    // Listen to hardware keyboard events (captures USB HID scanner input)
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
  }

  void _startVoiceLoop() async {
    if (_isVoiceLoopRunning) return;
    _isVoiceLoopRunning = true;

    while (mounted && _isScanningActive) {

      await VoiceService.instance.play(VoiceService.qrScan, owner: this);

      if (!mounted || !_isScanningActive) break;


      await Future.delayed(const Duration(seconds: 2));
    }

    _isVoiceLoopRunning = false;
  }

  @override
  void dispose() {
    _isScanningActive = false;
    VoiceService.instance.stop(owner: this);
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    _scanDebounceTimer?.cancel();
    _pulseController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  void _startScanProgress() {
    if (_isNavigating || _isScanningProgress) return;
    _isScanningActive = false;
    VoiceService.instance.stop(owner: this);
    setState(() {
      _isScanningProgress = true;
    });
    _progressController.forward(from: 0.0);
  }

  void _onScanComplete() {
    _scanDebounceTimer?.cancel();
    final scannedData = _scanBuffer.toString().trim();

    // Guard against mid-stream truncation: if JSON string starts with '{' but hasn't received '}' yet, keep waiting
    if (scannedData.startsWith('{') && !scannedData.endsWith('}')) {
      return;
    }

    _scanBuffer.clear();

    if (scannedData.isNotEmpty && mounted && !_isNavigating && !_isScanningProgress) {
      debugPrint("Full 1-Scan Data Complete: $scannedData");
      _pendingQrData = scannedData;
      _lastScannedData = scannedData;
      _startScanProgress();
    }
  }

  bool _handleKeyEvent(KeyEvent event) {
    // Block all key events if already navigating or processing progress to prevent duplicate screens
    if (_isNavigating || _isScanningProgress) {
      return true; // consumed
    }

    if (!mounted || ModalRoute.of(context)?.isCurrent != true) {
      return false;
    }

    // Only process key-down events
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return false;

    final now = DateTime.now();
    final timeDiff = now.difference(_lastKeyTime).inMilliseconds;

    // If gap between keystrokes is > 400ms, clear buffer for fresh scan
    if (timeDiff > 400) {
      _scanBuffer.clear();
    }
    _lastKeyTime = now;

    final String? character = event.character;
    final bool isEnter =
        event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter ||
        character == '\n' ||
        character == '\r';

    if (isEnter) {
      _onScanComplete();
      return true; // consumed
    }

    // Accumulate printable characters
    if (character != null &&
        character.isNotEmpty &&
        character != '\n' &&
        character != '\r') {
      _scanBuffer.write(character);

      // Inactivity debounce: If no new keys arrive for 150ms (end of 2D QR stream), complete scan on 1st attempt!
      _scanDebounceTimer?.cancel();
      _scanDebounceTimer = Timer(const Duration(milliseconds: 150), () {
        if (mounted && _scanBuffer.isNotEmpty && !_isScanningProgress && !_isNavigating) {
          _onScanComplete();
        }
      });
      return true; // consumed
    }

    return false; // let other handlers process
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<QrCodeBloc, QrCodeState>(
      listener: (context, state) {
        if (state is QrCodeDetectedState &&
            !_isNavigating &&
            !_isScanningProgress) {
          _pendingQrData = state.qrData;
          _lastScannedData = state.qrData;
          _startScanProgress();
        }
      },
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;

          // If currently in Submit Paper mode, back button returns to Entry Mode
          if (_isSubmittingMode) {
            setState(() {
              _isSubmittingMode = false;
            });
            return;
          }

          final shouldExit = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              backgroundColor: const Color(0xff1A2A4A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                "Exit App",
                style: TextStyle(color: Colors.white),
              ),
              content: const Text(
                "Are you sure you want to close the app?",
                style: TextStyle(color: Colors.white70),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text(
                    "No",
                    style: TextStyle(color: Colors.white60),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff2F6BFF),
                  ),
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text(
                    "Yes",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          );

          if (shouldExit == true) {
            SystemNavigator.pop();
          }
        },
        child: Scaffold(
          backgroundColor: const Color(0xff061731),
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 40.w),
                child: Column(
                  children: [
                    SizedBox(height: 40.h),

                    ScanHeader(
                      isSubmitting: _isSubmittingMode,
                      onToggleMode: () {
                        setState(() {
                          _isSubmittingMode = !_isSubmittingMode;
                        });
                      },
                    ),

                    SizedBox(height: 30.h),

                    // Scanner Animation Card
                    _ScannerAnimationCard(
                      isSubmitting: _isSubmittingMode,
                      pulseAnim: _pulseAnim,
                      isScanningProgress: _isScanningProgress,
                      progressValue: _progressController.value,
                    ),

                    SizedBox(height: 40.h),

                    // Instructions
                    _InstructionCard(
                      isSubmitting: _isSubmittingMode,
                    ),

                    SizedBox(height: 30.h),

                    // Last Scanned Info
                    if (_lastScannedData != null)
                      _LastScanCard(data: _lastScannedData!),

                    SizedBox(height: 40.h),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}



// ─────────────────────────────────────────
// Scanner Animation Card
// ─────────────────────────────────────────
class _ScannerAnimationCard extends StatelessWidget {
  final bool isSubmitting;
  final Animation<double> pulseAnim;
  final bool isScanningProgress;
  final double progressValue;

  const _ScannerAnimationCard({
    this.isSubmitting = false,
    required this.pulseAnim,
    required this.isScanningProgress,
    required this.progressValue,
  });

  @override
  Widget build(BuildContext context) {
    final int percent = (progressValue * 100).toInt();
    final Color mainColor = isScanningProgress
        ? const Color(0xff22C55E)
        : (isSubmitting ? const Color(0xff10B981) : const Color(0xff00F2FE));

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 30.h, horizontal: 30.w),
      decoration: BoxDecoration(
        color: isScanningProgress
            ? const Color(0xff0A2917)
            : (isSubmitting ? const Color(0xff06281E) : const Color(0xff0E2243)),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: mainColor.withValues(alpha: isScanningProgress ? 0.8 : 0.3),
          width: isScanningProgress ? 2.0 : 1.0,
        ),
      ),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: pulseAnim,
            builder: (context, child) {
              return Transform.scale(
                scale: isScanningProgress ? 1.0 : pulseAnim.value,
                child: child,
              );
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 1500.w,
              height: 350.h,
              padding: EdgeInsets.symmetric(vertical: 24.h, horizontal: 20.w),
              decoration: BoxDecoration(
                color: isScanningProgress
                    ? const Color(0xff0F3A22)
                    : (isSubmitting
                        ? const Color(0xff0B3829)
                        : const Color(0xff162846)),
                borderRadius: BorderRadius.circular(30.r),
                border: Border.all(
                  color: mainColor.withValues(alpha: 0.6),
                  width: 2.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: mainColor.withValues(
                      alpha: isScanningProgress ? 0.35 : 0.2,
                    ),
                    blurRadius: 25,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isScanningProgress
                        ? Icons.check_circle
                        : (isSubmitting
                            ? Icons.qr_code
                            : Icons.qr_code_scanner),
                    color: mainColor,
                    size: 150.sp,
                  ),
                  SizedBox(height: 12.h),
                  Text(
                    isScanningProgress
                        ? "CARD SCANNED!"
                        : (isSubmitting ? "READY TO SCAN" : "READY TO SCAN"),
                    style: TextStyle(
                      color: mainColor,
                      fontSize: 60.sp,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2.0,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 25.h),

          // ── Progress Bar & Text ──
          if (isScanningProgress) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(10.r),
              child: LinearProgressIndicator(
                value: progressValue,
                minHeight: 18.h,
                backgroundColor: const Color(0xff163D27),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xff22C55E),
                ),
              ),
            ),
            SizedBox(height: 16.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Verifying Candidate Details...",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 65.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  "$percent%",
                  style: TextStyle(
                    color: const Color(0xff22C55E),
                    fontSize: 75.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ] else ...[
            Text(
              isSubmitting
                  ? "Scan QR code of Admit Card/ OMR Sheet to Submit Paper"
                  : "Scan QR code of Admit Card on Scanner",
              style: TextStyle(
                color: Colors.white70,
                fontSize: 80.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              isSubmitting
                  ? "Scanner will automatically read the QR code & proceed to submission"
                  : "Scanner will automatically read the QR code",
              style: TextStyle(color: Colors.white38, fontSize: 75.sp),
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// Instruction Card
// ─────────────────────────────────────────
class _InstructionCard extends StatelessWidget {
  final bool isSubmitting;

  const _InstructionCard({this.isSubmitting = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(30.w),
      decoration: BoxDecoration(
        color: isSubmitting ? const Color(0xff06281E) : const Color(0xff0E2243),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: isSubmitting
              ? const Color(0xff10B981).withValues(alpha: 0.3)
              : Colors.white12,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                color: isSubmitting
                    ? const Color(0xff10B981)
                    : Colors.amberAccent,
                size: 55.sp,
              ),
              SizedBox(width: 30.w),
              Text(
                isSubmitting ? "HOW SUBMISSION WORKS" : "HOW IT WORKS",
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 85.sp,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),


          SizedBox(height: 14.h),
          _InstructionStep(
            number: "1",
            text: isSubmitting
                ? "Show QR code of Admit Card/ OMR Sheet on the scanner."
                : "Show QR code of admit card on the scanner.",
            color: isSubmitting ? const Color(0xff10B981) : const Color(0xff2F6BFF),
          ),
          SizedBox(height: 10.h),
          _InstructionStep(
            number: "2",
            text: isSubmitting
                ? "Verify candidate biometrics (Fingerprint & Face/Iris)."
                : "Scanner reads QR/Barcode automatically",
            color: isSubmitting ? const Color(0xff10B981) : const Color(0xff2F6BFF),
          ),
          SizedBox(height: 10.h),
          _InstructionStep(
            number: "3",
            text: isSubmitting
                ? "Attach scanned answer sheet & print thermal submission receipt."
                : "Candidate details appear on screen after successful scanning.",
            color: isSubmitting ? const Color(0xff10B981) : const Color(0xff2F6BFF),
          ),
        ],
      ),
    );
  }
}

class _InstructionStep extends StatelessWidget {
  final String number;
  final String text;
  final Color color;

  const _InstructionStep({
    required this.number,
    required this.text,
    this.color = const Color(0xff2F6BFF),
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 70.w,
          height: 75.w,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(10.r),
          ),
          alignment: Alignment.center,
          child: Text(
            number,
            style: TextStyle(
              color: color,
              fontSize: 45.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        SizedBox(width: 40.w),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: Colors.white70, fontSize: 50.sp),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────
// Last Scan Card
// ─────────────────────────────────────────
class _LastScanCard extends StatelessWidget {
  final String data;

  const _LastScanCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: const Color(0xff0F2A1A),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: const Color(0xff22C55E).withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.history, color: const Color(0xff22C55E), size: 55.sp),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Last Scanned",
                  style: TextStyle(
                    color: const Color(0xff22C55E),
                    fontSize: 55.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  data,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white60, fontSize: 52.sp),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
