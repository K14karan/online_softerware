import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:online_exam/feature/qrCode/presentation/qr_code_screen.dart';

import 'service/epson_scanner_service.dart';
import 'service/receipt_printer_service.dart';

class PaperSubmissionScreen extends StatefulWidget {
  final String candidateName;
  final String rollNo;
  final String submissionId;
  final String dob;
  final String examName;
  final String agencyName;
  final String centerName;
  final String hallNo;
  final String questionPaperNo;

  const PaperSubmissionScreen({
    super.key,
    this.candidateName = "Lakshay",
    this.rollNo = "6242805",
    this.submissionId = "SBKL301Z",
    this.dob = "01/01/1999",
    this.examName = "NEET EXAMINATION 2026",
    this.agencyName = "NATIONAL TESTING AGENCY",
    this.centerName = "GBSS PUBLIC SCHOOL, CIVIL LINES\nDELHI 110054",
    this.hallNo = "3",
    this.questionPaperNo = "78",
  });

  @override
  State<PaperSubmissionScreen> createState() => _PaperSubmissionScreenState();
}

class _PaperSubmissionScreenState extends State<PaperSubmissionScreen>
    with WidgetsBindingObserver {
  double _progress = 0.0;
  bool _isSubmitting = false;
  bool _completed = false;
  bool _printed = false;
  bool _isPrinting = false;
  String? _lastPrintStatus;
  Timer? _timer;

  // Epson Smart Panel State
  bool _isEpsonInstalled = false;
  bool _hasAutoLaunched = false;
  bool _isAutoAttached = false;
  DateTime? _lastLaunchTime;
  PlatformFile? _scannedFile;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkEpsonAppStatus(autoLaunch: true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('📱 [PaperSubmissionScreen] App Lifecycle State Changed: $state');
    if (state == AppLifecycleState.resumed) {
      debugPrint('🔄 [PaperSubmissionScreen] App Resumed! Checking for newly scanned documents...');
      EpsonScannerService.hideOverlayBanner();
      _checkAndAutoAttachRecentScan();
    }
  }

  Timer? _pollingTimer;

  void _startFolderPolling() {
    debugPrint('🔄 [PaperSubmissionScreen] Starting background folder polling timer (1.5s interval)...');
    _pollingTimer?.cancel();
    _pollingTimer =
        Timer.periodic(const Duration(milliseconds: 1500), (timer) {
      if (_scannedFile != null || _completed || !mounted) {
        debugPrint('⏹️ [PaperSubmissionScreen] Stopping polling timer (attached: ${_scannedFile != null}, completed: $_completed)');
        timer.cancel();
        return;
      }
      debugPrint('⏱️ [PaperSubmissionScreen] Folder polling tick...');
      _checkAndAutoAttachRecentScan();
    });
  }

  void _stopFolderPolling() {
    debugPrint('⏹️ [PaperSubmissionScreen] Stopping folder polling.');
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  Future<void> _checkAndAutoAttachRecentScan() async {
    if (!mounted || _scannedFile != null || _completed) return;

    final recentFile = await EpsonScannerService.findRecentScannedDocument(
      sinceTime: _lastLaunchTime ??
          DateTime.now().subtract(const Duration(minutes: 10)),
    );

    if (recentFile != null && mounted && _scannedFile == null) {
      debugPrint('🎉 [PaperSubmissionScreen] Scanned file auto-detected: ${recentFile.name} (${recentFile.path})');
      _stopFolderPolling();
      
      // Auto-bring online_exam app back to foreground!
      await EpsonScannerService.bringAppToForeground();

      setState(() {
        _scannedFile = recentFile;
        _isAutoAttached = true;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded,
                  color: Colors.white, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "📄 Exam Paper Auto-Detected! Submitting...",
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    Text(
                      "File: ${recentFile.name} (${(recentFile.size / 1024).toStringAsFixed(1)} KB)",
                      style:
                          const TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xff10B981),
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );

      // Auto-start final submission and thermal receipt print after 1 second
      debugPrint('🚀 [PaperSubmissionScreen] Scheduling auto-submission in 1 second...');
      Future.delayed(const Duration(milliseconds: 1000), () {
        if (mounted && !_isSubmitting && !_completed) {
          debugPrint('⚡ [PaperSubmissionScreen] Triggering auto-submission now!');
          _startFinalSubmission();
        }
      });
    }
  }

  Future<void> _checkEpsonAppStatus({bool autoLaunch = false}) async {
    final installed = await EpsonScannerService.isSmartPanelInstalled();
    if (!mounted) return;

    setState(() {
      _isEpsonInstalled = installed;
    });

    // Automatically launch Epson app if installed and not yet attached/launched
    if (installed && autoLaunch && !_hasAutoLaunched && _scannedFile == null) {
      _hasAutoLaunched = true;
      await Future.delayed(const Duration(milliseconds: 300));
      if (mounted) {
        _launchEpsonSmartPanel();
      }
    }
  }

  Future<void> _launchEpsonSmartPanel() async {
    _lastLaunchTime = DateTime.now();
    _startFolderPolling();
    final launched = await EpsonScannerService.launchSmartPanel();
    if (launched) {
      EpsonScannerService.showOverlayBanner();
    }
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              launched ? Icons.scanner : Icons.open_in_new,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                launched
                    ? "Opening Epson DocumentScan... Connect ES-60W via Wi-Fi & Scan."
                    : "Epson DocumentScan not found. Opening Play Store...",
              ),
            ),
          ],
        ),
        backgroundColor: launched
            ? const Color(0xff2F6BFF)
            : const Color(0xffF59E0B),
        duration: const Duration(seconds: 4),
      ),
    );

    // Refresh installation status after user returns
    await _checkEpsonAppStatus(autoLaunch: false);
  }

  Future<void> _pickScannedPdf() async {
    final file = await EpsonScannerService.pickScannedDocument();
    if (file != null && mounted) {
      setState(() {
        _scannedFile = file;
        _isAutoAttached = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "Exam Paper Attached: ${file.name} (${(file.size / 1024).toStringAsFixed(1)} KB)",
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xff22C55E),
          duration: const Duration(seconds: 4),
        ),
      );
    }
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
      _lastPrintStatus = "Sending to thermal printer...";
    });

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
      candidateName: widget.candidateName,
      rollNo: widget.rollNo,
      submissionId: widget.submissionId,
      dob: widget.dob,
      examName: widget.examName,
      agencyName: widget.agencyName,
      centerName: widget.centerName,
      hallNo: widget.hallNo,
      questionPaperNo: widget.questionPaperNo,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    setState(() {
      _isPrinting = false;
      _lastPrintStatus = result.isSuccess ? "Print Success" : result.message;
    });

    if (result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(child: Text("Receipt Printed! (${result.message})")),
            ],
          ),
          backgroundColor: const Color(0xff22C55E),
          duration: const Duration(seconds: 5),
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
    EpsonScannerService.hideOverlayBanner();
    _stopFolderPolling();
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final percent = (_progress * 100).toInt();

    return Scaffold(
      backgroundColor: const Color(0xff081B3B),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 40.w, vertical: 24.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(height: 10.h),

                  // ── Hardware Integration Header Badge ──
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 24.w,
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xff1E293B),
                      borderRadius: BorderRadius.circular(30.r),
                      border: Border.all(
                        color: const Color(0xff3B82F6).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.print_outlined,
                          color: Color(0xff60A5FA),
                          size: 18,
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          "EPSON ES-60W SCANNER INTEGRATION",
                          style: TextStyle(
                            color: const Color(0xff93C5FD),
                            fontSize: 48.sp,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 20.h),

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

                  Text(
                    _completed
                        ? 'Your scanned exam paper & thermal receipt have been processed.'
                        : 'Scan exam sheet using Epson ES-60W Scanner & submit.',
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

                  // ── Epson DocumentScan Integration Steps (When not finished) ──
                  if (!_completed) ...[
                    // Step 1 Card: Launch Epson DocumentScan App
                    _StepCard(
                      stepNumber: "STEP 1",
                      title: "Launch Epson DocumentScan",
                      subtitle: _isEpsonInstalled
                          ? "Epson DocumentScan app detected. Auto-launching scanner app..."
                          : "Epson DocumentScan app not found. Tap to open Play Store and install.",
                      icon: Icons.scanner_rounded,
                      buttonText: _isEpsonInstalled
                          ? "Re-open Epson DocumentScan"
                          : "Install from Play Store",
                      badgeText: _isEpsonInstalled
                          ? "INSTALLED"
                          : "NOT INSTALLED",
                      badgeColor: _isEpsonInstalled
                          ? const Color(0xff10B981)
                          : const Color(0xffEF4444),
                      onPressed: _launchEpsonSmartPanel,
                    ),

                    SizedBox(height: 16.h),

                    // Step 2 Card: Pick Scanned Exam PDF
                    _StepCard(
                      stepNumber: "STEP 2",
                      title: "Attach Scanned Exam Document",
                      subtitle: _scannedFile != null
                          ? "File Attached: ${_scannedFile!.name} (${(_scannedFile!.size / 1024).toStringAsFixed(1)} KB)"
                          : "Select the PDF/Image generated by Epson DocumentScan.",
                      icon: Icons.attach_file_rounded,
                      buttonText: _scannedFile != null
                          ? "Change Attached File"
                          : "Select Scanned PDF",
                      badgeText: _scannedFile != null
                          ? (_isAutoAttached ? "AUTO-ATTACHED" : "ATTACHED")
                          : "FILE REQUIRED",
                      badgeColor: _scannedFile != null
                          ? const Color(0xff10B981)
                          : const Color(0xff64748B),
                      onPressed: _pickScannedPdf,
                    ),

                    SizedBox(height: 24.h),

                    // Step 3: Final Submit Button
                    SizedBox(
                      width: double.infinity,
                      height: 60.h,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _scannedFile != null
                              ? const Color(0xff10B981)
                              : const Color(0xff334155),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                          elevation: 4,
                        ),
                        onPressed: _scannedFile != null && !_isSubmitting
                            ? _startFinalSubmission
                            : null,
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.cloud_upload,
                                color: Colors.white,
                              ),
                        label: Text(
                          _isSubmitting
                              ? "Submitting Paper..."
                              : "STEP 3 - SUBMIT EXAM & PRINT RECEIPT",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 60.sp,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                  SizedBox(height: 25),
                  // ── Checklist & Confirmation Cards (When Complete) ──
                  if (_completed) ...[
                    _ChecklistCard(answerCollected: true, uploaded: true),
                    SizedBox(height: 20.h),
                    _SubmissionConfirmedCard(
                      candidateName: widget.candidateName,
                      rollNo: widget.rollNo,
                      submissionId: widget.submissionId,
                      fileName: _scannedFile?.name ?? "Exam_AnswerSheet.pdf",
                    ),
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

                    if (_lastPrintStatus != null) ...[
                      SizedBox(height: 10.h),
                      Text(
                        _lastPrintStatus!,
                        style: TextStyle(
                          color: _lastPrintStatus!.contains("Success")
                              ? const Color(0xff22C55E)
                              : Colors.amberAccent,
                          fontSize: 52.sp,
                        ),
                      ),
                    ],
                  ],

                  SizedBox(height: 30.h),
                ],
              ),
            ),

            // ── Logout Button (top-right, only when complete) ──
            if (_completed)
              Positioned(top: 16.h, right: 36.w, child: _LogoutButton()),
          ],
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
  final IconData icon;
  final String buttonText;
  final String badgeText;
  final Color badgeColor;
  final VoidCallback onPressed;

  const _StepCard({
    required this.stepNumber,
    required this.title,
    required this.subtitle,
    required this.icon,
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
            children: [
              Icon(icon, color: Colors.white, size: 30),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 68.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4.h),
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
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff2563EB),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r),
                ),
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 10.h),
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
          _CheckRow(
            label: 'Epson ES-60W Document Scanned',
            done: answerCollected,
          ),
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
              color: done ? Colors.white : Colors.white54,
              fontSize: 62.sp,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// Submission Confirmed Card
// ─────────────────────────────────────────
class _SubmissionConfirmedCard extends StatelessWidget {
  final String candidateName;
  final String rollNo;
  final String submissionId;
  final String fileName;

  const _SubmissionConfirmedCard({
    required this.candidateName,
    required this.rollNo,
    required this.submissionId,
    required this.fileName,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateStr =
        '${now.day.toString().padLeft(2, '0')}-${now.month.toString().padLeft(2, '0')}-${now.year}, '
        '${(now.hour % 12 == 0 ? 12 : now.hour % 12).toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} '
        '${now.hour < 12 ? 'AM' : 'PM'}';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(30.w),
      decoration: BoxDecoration(
        color: const Color(0xff0F1E12),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: const Color(0xff22C55E).withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.check_circle,
                color: const Color(0xff22C55E),
                size: 55.sp,
              ),
              SizedBox(width: 8.w),
              Text(
                'SUBMISSION CONFIRMED',
                style: TextStyle(
                  color: const Color(0xff22C55E),
                  fontSize: 58.sp,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            'Candidate: $candidateName',
            style: TextStyle(
              color: Colors.white,
              fontSize: 62.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'Roll No: $rollNo',
            style: TextStyle(color: Colors.white70, fontSize: 60.sp),
          ),
          SizedBox(height: 4.h),
          Text(
            'SubmissionID: $submissionId',
            style: TextStyle(
              color: const Color(0xff22C55E),
              fontSize: 62.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'Attached Document: $fileName',
            style: TextStyle(color: Colors.white70, fontSize: 54.sp),
          ),
          SizedBox(height: 6.h),
          Text(
            dateStr,
            style: TextStyle(color: Colors.white54, fontSize: 60.sp),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// Logout Button
// ─────────────────────────────────────────
class _LogoutButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: () {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const QrCodeScreen()),
          (route) => false,
        );
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xffDC2626),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10.r),
        ),
        padding: EdgeInsets.symmetric(horizontal: 30.w, vertical: 8.h),
      ),
      icon: Icon(Icons.logout, color: Colors.white, size: 70.sp),
      label: Text(
        'Logout',
        style: TextStyle(
          color: Colors.white,
          fontSize: 62.sp,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
