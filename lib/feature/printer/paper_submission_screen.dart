import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:online_exam/feature/qrCode/presentation/qr_code_screen.dart';

import 'service/receipt_printer_service.dart';

class PaperSubmissionScreen extends StatefulWidget {
  final String candidateName;
  final String rollNo;
  final String submissionId;

  const PaperSubmissionScreen({
    super.key,
    this.candidateName = "Pankaj Kumar",
    this.rollNo = "0411026789",
    this.submissionId = "SBKL301Z",
  });

  @override
  State<PaperSubmissionScreen> createState() => _PaperSubmissionScreenState();
}

class _PaperSubmissionScreenState extends State<PaperSubmissionScreen> {
  double _progress = 0.0;
  bool _completed = false;
  bool _printed = false;
  bool _isPrinting = false;
  String? _lastPrintStatus;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startProgress();
  }

  void _startProgress() {
    _timer = Timer.periodic(const Duration(milliseconds: 40), (timer) {
      if (!mounted) return;
      setState(() {
        _progress += 0.01;
        if (_progress >= 1.0) {
          _progress = 1.0;
          _completed = true;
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
      _lastPrintStatus = "Sending to printer...";
    });

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: const [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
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
              padding: EdgeInsets.symmetric(horizontal: 50.w, vertical: 30.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(height: 20.h),

                  // ── Status Dot + Label ──
                  if (_completed) _StatusHeader(),

                  SizedBox(height: _completed ? 24.h : 0),

                  // ── Upload Icon ──
                  _UploadIcon(completed: _completed),

                  SizedBox(height: 24.h),

                  // ── Title ──
                  Text(
                    _completed
                        ? 'Exam Paper Submitting\nSuccessfully!'
                        : 'Submitting Your Exam Paper',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 100.sp,
                      fontWeight: FontWeight.bold,
                      height: 1.3,
                    ),
                  ),

                  SizedBox(height: 10.h),

                  Text(
                    _completed
                        ? 'Your exam has been securely recorded'
                        : 'Collecting your answersheet, Please wait...',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54, fontSize: 65.sp),
                  ),

                  SizedBox(height: 30.h),

                  // ── Progress Bar ──
                  _ProgressBar(progress: _progress),

                  SizedBox(height: 14.h),

                  // ── Percent ──
                  Text(
                    '$percent%',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 100.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  SizedBox(height: 24.h),

                  // ── Checklist Card ──
                  _ChecklistCard(
                    answerCollected: _progress >= 0.5,
                    uploaded: _completed,
                  ),

                  SizedBox(height: 20.h),

                  // ── Submission Confirmed Card ──
                  if (_completed) ...[
                    _SubmissionConfirmedCard(
                      candidateName: widget.candidateName,
                      rollNo: widget.rollNo,
                      submissionId: widget.submissionId,
                    ),
                    SizedBox(height: 20.h),

                    // Manual Re-print button
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xff2F6BFF),
                        padding: EdgeInsets.symmetric(horizontal: 40.w, vertical: 14.h),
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
                                  color: Colors.white, strokeWidth: 2),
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
// Status Header
// ─────────────────────────────────────────
class _StatusHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
            color: Color(0xff22C55E),
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: 8.w),
        Text(
          'SUBMISSION COMPLETE',
          style: TextStyle(
            color: const Color(0xff22C55E),
            fontSize: 62.sp,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
      ],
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
      width: 450.w,
      height: 450.w,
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
            size: 350.w,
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
          _CheckRow(label: 'Answer sheet collected', done: answerCollected),
          _CheckRow(label: 'Uploading to secure server', done: uploaded),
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
              fontSize: 68.sp,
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

  const _SubmissionConfirmedCard({
    required this.candidateName,
    required this.rollNo,
    required this.submissionId,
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
        border: Border.all(color: const Color(0xff22C55E).withValues(alpha: 0.4)),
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
            style: TextStyle(color: Colors.white, fontSize: 62.sp, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 4.h),
          Text(
            'Roll No: $rollNo',
            style: TextStyle(color: Colors.white70, fontSize: 60.sp),
          ),
          SizedBox(height: 4.h),
          Text(
            'SubmissionID: $submissionId',
            style: TextStyle(color: const Color(0xff22C55E), fontSize: 62.sp, fontWeight: FontWeight.bold),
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
          MaterialPageRoute(
            builder: (_) => const QrCodeScreen(),
          ),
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
