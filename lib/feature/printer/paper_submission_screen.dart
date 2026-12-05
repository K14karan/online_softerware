import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:online_exam/feature/admitCard/model/candidate_model.dart';
import 'package:online_exam/feature/qrCode/presentation/qr_code_screen.dart';
import 'package:online_exam/feature/sheet.dart';

import '../../core/services/voice_service.dart';

import 'service/epson_scanner_service.dart';
import 'service/receipt_printer_service.dart';
import 'service/submission_storage_service.dart';

class PaperSubmissionScreen extends StatefulWidget {
  final CandidateModel? candidate;
  final String? _candidateName;
  final String? _rollNo;
  final String? _submissionId;
  final String? _dob;
  final String? _examName;
  final String? _agencyName;
  final String? _centerName;
  final String? _hallNo;
  final String? _questionPaperNo;

  const PaperSubmissionScreen({
    super.key,
    this.candidate,
    String? candidateName,
    String? rollNo,
    String? submissionId,
    String? dob,
    String? examName,
    String? agencyName,
    String? centerName,
    String? hallNo,
    String? questionPaperNo,
  }) : _candidateName = candidateName,
       _rollNo = rollNo,
       _submissionId = submissionId,
       _dob = dob,
       _examName = examName,
       _agencyName = agencyName,
       _centerName = centerName,
       _hallNo = hallNo,
       _questionPaperNo = questionPaperNo;

  String get candidateName => candidate?.name.isNotEmpty == true
      ? candidate!.name
      : (_candidateName?.isNotEmpty == true ? _candidateName! : "Candidate");

  String get rollNo => candidate?.rollNo.isNotEmpty == true
      ? candidate!.rollNo
      : (_rollNo ?? "");

  String get submissionId =>
      _submissionId ??
      (rollNo.isNotEmpty
          ? "SUB-$rollNo"
          : "SUB-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}");

  String get dob =>
      candidate?.dob.isNotEmpty == true ? candidate!.dob : (_dob ?? "");

  String get examName => candidate?.examination.isNotEmpty == true
      ? candidate!.examination
      : (_examName ?? "EXAMINATION 2026");

  String get agencyName => _agencyName ?? "Bhartiya Parikshaa Products";

  // String get centerName =>
  //     candidate?.centre.isNotEmpty == true
  //         ? candidate!.centre
  //         : (_centerName ?? "Exam Centre");
  String get centerName => candidate?.centre.isNotEmpty == true
      ? "BPP Zone Noida"
      : (_centerName ?? "Exam Centre");

  String get hallNo => candidate?.room.isNotEmpty == true
      ? candidate!.room
      : (_hallNo ?? "0019");

  String get questionPaperNo => _questionPaperNo ?? "01";

  @override
  State<PaperSubmissionScreen> createState() => _PaperSubmissionScreenState();
}

class _PaperSubmissionScreenState extends State<PaperSubmissionScreen>
    with WidgetsBindingObserver {
  String get candidateName => widget.candidateName;
  String get rollNo => widget.rollNo;
  String get submissionId => widget.submissionId;
  String get dob => widget.dob;
  String get examName => widget.examName;
  String get agencyName => widget.agencyName;
  String get centerName => widget.centerName;
  String get hallNo => widget.hallNo;
  String get questionPaperNo => widget.questionPaperNo;
  double _progress = 0.0;
  bool _isSubmitting = false;
  bool _completed = false;
  bool _printed = false;
  bool _isPrinting = false;
  Timer? _timer;

  // Epson USB Scanner State
  bool _isUsbScannerConnected = false;
  String _usbScannerModel = "Epson ES-60W";
  bool _isScanningUsb = false;
  String? _scanStatusMessage;

  // Attached File State
  PlatformFile? _scannedFile;

  @override
  void initState() {
    super.initState();
    VoiceService.instance.play(VoiceService.submission, owner: this);
    WidgetsBinding.instance.addObserver(this);
    _checkUsbScannerConnection();
    SubmissionStorageService.initStorageDirectory();
  }

  String? selectedType;
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint(
      '📱 [PaperSubmissionScreen] App Lifecycle State Changed: $state',
    );
    if (state == AppLifecycleState.resumed) {
      _checkUsbScannerConnection();
    }
  }

  /// Checks if Epson scanner is physically connected via USB OTG
  Future<void> _checkUsbScannerConnection() async {
    try {
      final info = await EpsonScannerService.getUsbScannerInfo();
      if (!mounted) return;
      setState(() {
        _isUsbScannerConnected = info['connected'] == true;
        if (info['productName'] != null &&
            info['productName'].toString().isNotEmpty) {
          _usbScannerModel = info['productName'].toString();
        }
      });
      debugPrint(
        '🔌 [PaperSubmissionScreen] USB Scanner connected: $_isUsbScannerConnected ($_usbScannerModel)',
      );
    } catch (e) {
      debugPrint('⚠️ [PaperSubmissionScreen] Error checking USB scanner: $e');
    }
  }

  /// Directly scans sheet from connected Epson scanner via USB OTG SDK
  Future<void> _startUsbScan() async {
    if (_isScanningUsb || _isSubmitting || _completed) return;

    if (selectedType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select type (Answer Sheet / OMR Sheet) first!"),
          backgroundColor: Color(0xffEF4444),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    setState(() {
      _isScanningUsb = true;
      _scanStatusMessage = "Connecting to $_usbScannerModel...";
    });

    try {
      setState(() {
        _scanStatusMessage = "Feeding & scanning exam sheet...";
      });

      final file = await EpsonScannerService.scanViaUsb(
        dpi: 200,
        isColor: true,
        candidateName: candidateName,
        rollNo: rollNo,
      );

      if (file != null && mounted) {
        setState(() {
          _scannedFile = file;
          _isScanningUsb = false;
          _scanStatusMessage = null;
        });

        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "📄 Exam Paper Scanned Successfully via USB!",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        "File: ${file.name} (${(file.size / 1024).toStringAsFixed(1)} KB)",
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xff10B981),
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );

        // Auto-start final submission and thermal receipt print after 1 second
        debugPrint(
          '🚀 [PaperSubmissionScreen] Scheduling auto-submission in 1 second...',
        );
        Future.delayed(const Duration(milliseconds: 1000), () {
          if (mounted && !_isSubmitting && !_completed) {
            debugPrint(
              '⚡ [PaperSubmissionScreen] Triggering auto-submission now!',
            );
            _startFinalSubmission();
          }
        });
      } else {
        throw Exception("No file returned from scanner");
      }
    } catch (e) {
      debugPrint('❌ [PaperSubmissionScreen] USB Scan failed: $e');
      if (!mounted) return;
      setState(() {
        _isScanningUsb = false;
        _scanStatusMessage = null;
      });

      String errorMsg = e
          .toString()
          .replaceAll("Exception: ", "")
          .replaceAll("PlatformException(SCAN_ERROR, ", "")
          .replaceAll(", null, null)", "");

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.error_outline_rounded, color: Color(0xffEF4444)),
              SizedBox(width: 8),
              Text("Scanner Alert"),
            ],
          ),
          content: Text(errorMsg),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _checkUsbScannerConnection();
              },
              child: const Text("OK"),
            ),
          ],
        ),
      );
    }
  }

  void _showConnectUsbDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Text(
              "USB Scanner Required",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        content: const Text(
          "Please plug the Scanner into the tablet using the USB OTG adapter and turn the scanner ON. "
          "If a system prompt appears asking for USB permission, tap 'OK'.",
          style: TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _checkUsbScannerConnection();
            },
            child: const Text("Check Again"),
          ),
        ],
      ),
    );
  }

  void _startFinalSubmission() {
    if (_isSubmitting || _completed) return;

    if (_scannedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Please attach the scanned exam PDF before submitting!",
          ),
          backgroundColor: Color(0xffEF4444),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
      _progress = 0.0;
    });

    _timer = Timer.periodic(const Duration(milliseconds: 40), (timer) {
      if (!mounted) return;
      setState(() {
        _progress += 0.02;
        if (_progress >= 1.0) {
          _progress = 1.0;
          _completed = true;
          _isSubmitting = false;
          timer.cancel();
          VoiceService.instance.stop(owner: this);

          // Automatically persist submission record & copy PDF to device internal storage
          SubmissionStorageService.saveSubmission(
            candidateName: candidateName,
            rollNo: rollNo,
            submissionId: submissionId,
            dob: dob,
            examName: examName,
            centerName: centerName,
            hallNo: hallNo,
            questionPaperNo: questionPaperNo,
            scannedFile: _scannedFile,
          );

          // Auto-print thermal receipt on successful submission
          if (!_printed) {
            _printed = true;
            _triggerReceiptPrint();
          }
        }
      });
    });
  }

  void _triggerReceiptPrint() async {
    if (!mounted || _isPrinting) return;

    setState(() {
      _isPrinting = true;
    });
    final receiptVoice =
        VoiceService.instance.play(VoiceService.receipt, owner: this);

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            ),
            SizedBox(width: 12),
            Expanded(child: Text("Sending Receipt to Thermal Printer...")),
          ],
        ),
        backgroundColor: const Color(0xff2F6BFF),
        duration: const Duration(seconds: 4),
      ),
    );

    final result = await ReceiptPrinterService.printExamReceipt(
      candidateName: candidateName,
      rollNo: rollNo,
      submissionId: submissionId,
      dob: dob,
      examName: examName,
      agencyName: agencyName,
      centerName: centerName,
      apmSerialNo: "001",
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    setState(() {
      _isPrinting = false;
    });

    if (result.isSuccess) {
      // Let the receipt prompt finish so the next screen's prompt
      // doesn't cut it off mid-sentence.
      await receiptVoice.timeout(const Duration(seconds: 5), onTimeout: () {});
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => selectedType == 'paper'
              ? SuccessfulScreen(
                  answerSheetPath: _scannedFile?.path,
                  candidateName: candidateName,
                  rollNo: rollNo,
                  examName: examName,
                )
              : const SuccessfulScreen(),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(child: Text(result.message)),
            ],
          ),
          backgroundColor: const Color(0xffEF4444),
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: "Retry",
            textColor: Colors.white,
            onPressed: _triggerReceiptPrint,
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    VoiceService.instance.stop(owner: this);
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final percent = (_progress * 100).toInt();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => const QrCodeScreen(isSubmitting: true),
          ),
          (route) => false,
        );
      },
      child: Scaffold(
        backgroundColor: const Color(0xff081B3B),
        body: SafeArea(
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(height: 10.h),

                    // ── Scanned Candidate Profile Banner ──
                    if (widget.candidate != null) ...[
                      Container(
                        width: double.infinity,
                        margin: EdgeInsets.only(bottom: 16.h),
                        padding: EdgeInsets.symmetric(
                          horizontal: 20.w,
                          vertical: 12.h,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xff0E2243),
                          borderRadius: BorderRadius.circular(16.r),
                          border: Border.all(
                            color: const Color(
                              0xff3B82F6,
                            ).withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 36.r,
                              backgroundColor: const Color(0xff2F6BFF),
                              backgroundImage: widget.candidate!
                                  .getImageProvider(),
                              child:
                                  widget.candidate!.getImageProvider() == null
                                  ? const Icon(
                                      Icons.person,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                            SizedBox(width: 14.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    candidateName,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 54.sp,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 2.h),
                                  Text(
                                    "Roll: $rollNo | $examName",
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 42.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // ── Upload / Completion Icon ──
                    _UploadIcon(completed: _completed),

                    SizedBox(height: 20.h),

                    // ── Title ──
                    Text(
                      _completed
                          ? 'Exam Paper Submitted\nSuccessfully!'
                          : 'Submit Exam Answer Sheet',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 90.sp,
                        fontWeight: FontWeight.bold,
                        height: 1.3,
                      ),
                    ),


                    SizedBox(height: 8.h),
                    DropdownButtonFormField<String>(
                      value: selectedType,
                      dropdownColor: const Color(0xff0E2243),
                      style: const TextStyle(color: Colors.white),
                      iconEnabledColor: Colors.white70,
                      decoration: const InputDecoration(
                        labelText: 'Select Type',
                        labelStyle: TextStyle(color: Colors.white70),
                        border: OutlineInputBorder(),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: Colors.white38),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'paper', child: Text('Answer Sheet')),
                        DropdownMenuItem(
                          value: 'omr_sheet',
                          child: Text('OMR Sheet'),
                        ),
                      ],
                      // Lock the type once scanning/submission has started
                      onChanged: (_isScanningUsb || _isSubmitting || _completed)
                          ? null
                          : (value) {
                              setState(() {
                                selectedType = value;
                              });
                            },
                    ),
                    SizedBox(height: 8.h),

                    Text(
                      _completed
                          ? 'Your scanned exam paper & thermal receipt have been processed.'
                          : '',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54, fontSize: 58.sp),
                    ),

                    SizedBox(height: 24.h),

                    // ── Progress Bar & Percentage (Only when submitting or complete) ──
                    if (_isSubmitting || _completed) ...[
                      _ProgressBar(progress: _progress),
                      SizedBox(height: 10.h),
                      Text(
                        '$percent%',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 90.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 20.h),
                    ],

                    // ── Epson USB Scanner Integration Steps (When not finished) ──
                    if (!_completed) ...[
                      // USB Scanner Connection Banner
                      Container(
                        margin: EdgeInsets.only(bottom: 16.h),
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 12.h,
                        ),
                        decoration: BoxDecoration(
                          color: _isUsbScannerConnected
                              ? const Color(0xff064E3B)
                              : const Color(0xff1E293B),
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(
                            color: _isUsbScannerConnected
                                ? const Color(0xff10B981)
                                : const Color(0xff475569),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _isUsbScannerConnected
                                  ? Icons.usb_rounded
                                  : Icons.usb_off_rounded,
                              color: _isUsbScannerConnected
                                  ? const Color(0xff34D399)
                                  : const Color(0xff94A3B8),
                              size: 26,
                            ),
                            SizedBox(width: 12.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _isUsbScannerConnected
                                        ? "USB Scanner Connected: $_usbScannerModel"
                                        : "Scanner Not Detected on USB",
                                    style: TextStyle(
                                      color: _isUsbScannerConnected
                                          ? const Color(0xffA7F3D0)
                                          : const Color(0xffF1F5F9),
                                      fontSize: 52.sp,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 2.h),
                                  Text(
                                    _isUsbScannerConnected
                                        ? "Ready for direct in-app scanning via OTG."
                                        : "Connect  with USB OTG cable & turn ON.",
                                    style: TextStyle(
                                      color: _isUsbScannerConnected
                                          ? const Color(0xff6EE7B7)
                                          : const Color(0xff94A3B8),
                                      fontSize: 44.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.refresh,
                                color: Colors.white70,
                                size: 22,
                              ),
                              tooltip: "Refresh Scanner Connection",
                              onPressed: _checkUsbScannerConnection,
                            ),
                          ],
                        ),
                      ),

                      // Step 1: In-App USB Document Scan
                      if (_isScanningUsb) ...[
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(24.w),
                          decoration: BoxDecoration(
                            color: const Color(0xff0F172A),
                            borderRadius: BorderRadius.circular(16.r),
                            border: Border.all(
                              color: const Color(0xff2563EB),
                              width: 2,
                            ),
                          ),
                          child: Column(
                            children: [
                              const SizedBox(
                                width: 36,
                                height: 36,
                                child: CircularProgressIndicator(
                                  color: Color(0xff3B82F6),
                                  strokeWidth: 3,
                                ),
                              ),
                              SizedBox(height: 16.h),
                              Text(
                                _scanStatusMessage ?? "Scanning in progress...",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 58.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: 6.h),
                              Text(
                                "Please keep the sheet straight in the scanner feeder.",
                                style: TextStyle(
                                  color: Colors.white60,
                                  fontSize: 46.sp,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 16.h),
                      ] else ...[
                        _StepCard(
                          stepNumber: "SCAN & SUBMIT",
                          title: _scannedFile != null ? "" : "",
                          subtitle: _scannedFile != null
                              ? "File: ${_scannedFile!.name} (${(_scannedFile!.size / 1024).toStringAsFixed(1)} KB)"
                              : (_isUsbScannerConnected ? "" : ""),
                          // icon: _scannedFile != null
                          //     ? Icons.check_circle_outline_rounded
                          //     : Icons.scanner_rounded,
                          buttonText: _scannedFile != null
                              ? "Re-scan Paper (USB)"
                              : (_isUsbScannerConnected
                                    ? "Click Here to Scan & Submit"
                                    : "Please Connect Scanner & Try Again"),
                          badgeText: _scannedFile != null
                              ? "SCANNED & ATTACHED"
                              : (_isUsbScannerConnected
                                    ? "READY TO SCAN"
                                    : "USB NOT DETECTED"),
                          badgeColor:
                              (_scannedFile != null || _isUsbScannerConnected)
                              ? const Color(0xff10B981)
                              : const Color(0xffF59E0B),
                          onPressed: _isUsbScannerConnected
                              ? _startUsbScan
                              : _showConnectUsbDialog,
                        ),
                        SizedBox(height: 16.h),
                      ],
                    ],
                    SizedBox(height: 25),
                    // ── Checklist & Confirmation Cards (When Complete) ──
                    if (_completed) ...[
                      _ChecklistCard(answerCollected: true, uploaded: true),
                      SizedBox(height: 20.h),

                      // Manual Re-print button
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xff2F6BFF),
                          padding: EdgeInsets.symmetric(
                            horizontal: 40.w,
                            vertical: 14.h,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        onPressed: _isPrinting ? null : _triggerReceiptPrint,
                        icon: _isPrinting
                            ? SizedBox(
                                width: 50.w,
                                height: 50.w,
                                child: const CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.print, color: Colors.white),
                        label: Text(
                          _isPrinting ? "Printing..." : "Print Receipt Again",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 62.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],

                    SizedBox(height: 30.h),
                  ],
                ),
              ),

              // ── Top Bar Navigation ──
              // else
              //   Positioned(
              //     top: 16.h,
              //     left: 20.w,
              //     child: IconButton(
              //       icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white70),
              //       onPressed: () {
              //         Navigator.pushAndRemoveUntil(
              //           context,
              //           MaterialPageRoute(
              //             builder: (_) => const QrCodeScreen(isSubmitting: true),
              //           ),
              //           (route) => false,
              //         );
              //       },
              //     ),
              //   ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// Step Card Component
// ─────────────────────────────────────────
class _StepCard extends StatelessWidget {
  final String stepNumber;
  final String title;
  final String subtitle;
  // final IconData icon;
  final String buttonText;
  final String badgeText;
  final Color badgeColor;
  final VoidCallback onPressed;

  const _StepCard({
    required this.stepNumber,
    required this.title,
    required this.subtitle,
    // required this.icon,
    required this.buttonText,
    required this.badgeText,
    required this.badgeColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: const Color(0xff0F172A),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: const Color(0xff334155), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: const Color(0xff2F6BFF).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  stepNumber,
                  style: TextStyle(
                    color: const Color(0xff60A5FA),
                    fontSize: 50.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(color: badgeColor.withValues(alpha: 0.5)),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    color: badgeColor,
                    fontSize: 45.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              // Icon(icon, color: Colors.white, size: 30),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Text(
                    //   title,
                    //   style: TextStyle(
                    //     color: Colors.white,
                    //     fontSize: 68.sp,
                    //     fontWeight: FontWeight.bold,
                    //   ),
                    // ),
                    // SizedBox(height: 4.h),
                    Text(
                      subtitle,
                      style: TextStyle(color: Colors.white60, fontSize: 54.sp),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),

          // Align(
          //   alignment: AlignmentGeometry.center,
          //   child: ElevatedButton.icon(
          //
          //     style: ElevatedButton.styleFrom(
          //       backgroundColor: const Color(0xff2563EB),
          //       shape: RoundedRectangleBorder(
          //         borderRadius: BorderRadius.circular(10.r),
          //       ),
          //       padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 10.h),
          //     ),
          //     onPressed: onPressed,
          //     icon: const Icon(Icons.arrow_forward, color: Colors.white),
          //     label: Text(
          //       buttonText,
          //       style: TextStyle(
          //         color: Colors.white,
          //         fontSize: 54.sp,
          //         fontWeight: FontWeight.bold,
          //       ),
          //     ),
          //   ),
          // ),
          Align(
            alignment: Alignment.center,
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff2563EB),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: 24.w,
                    vertical: 10.h,
                  ),
                ),
                onPressed: onPressed,
                icon: const Icon(Icons.arrow_forward, color: Colors.white),
                label: Text(
                  buttonText,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 54.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// Upload Icon (cloud → checkmark)
// ─────────────────────────────────────────
class _UploadIcon extends StatelessWidget {
  final bool completed;

  const _UploadIcon({required this.completed});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      width: 400.w,
      height: 400.w,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: completed ? const Color(0xff22C55E) : const Color(0xff2F6BFF),
          width: 2.5,
        ),
        color: completed ? const Color(0xff0F2A1A) : const Color(0xff0F1E3A),
      ),
      child: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: Icon(
            completed
                ? Icons.check_circle_outline
                : Icons.cloud_upload_outlined,
            key: ValueKey(completed),
            color: completed
                ? const Color(0xff22C55E)
                : const Color(0xff4FA3FF),
            size: 300.w,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// Progress Bar
// ─────────────────────────────────────────
class _ProgressBar extends StatelessWidget {
  final double progress;

  const _ProgressBar({required this.progress});

  @override
  Widget build(BuildContext context) {
    final isComplete = progress >= 1.0;

    return ClipRRect(
      borderRadius: BorderRadius.circular(8.r),
      child: LinearProgressIndicator(
        value: progress,
        minHeight: 10.h,
        backgroundColor: const Color(0xff1E2A45),
        valueColor: AlwaysStoppedAnimation<Color>(
          isComplete ? const Color(0xff22C55E) : const Color(0xff2F6BFF),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// Checklist Card
// ─────────────────────────────────────────
class _ChecklistCard extends StatelessWidget {
  final bool answerCollected;
  final bool uploaded;

  const _ChecklistCard({required this.answerCollected, required this.uploaded});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: const Color(0xff111827),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          _CheckRow(label: 'Answer Sheet Uploaded to Server', done: uploaded),
        ],
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  final String label;
  final bool done;

  const _CheckRow({required this.label, required this.done});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: Icon(
              done ? Icons.check_circle : Icons.radio_button_unchecked,
              key: ValueKey(done),
              color: done ? const Color(0xff22C55E) : Colors.white38,
              size: 55.sp,
            ),
          ),
          SizedBox(width: 22.w),
          Text(
            label,
            style: TextStyle(
              color: done ? Colors.green : Colors.white54,
              fontWeight: FontWeight.w900,
              fontSize: 62.sp,
            ),
          ),
        ],
      ),
    );
  }
}
