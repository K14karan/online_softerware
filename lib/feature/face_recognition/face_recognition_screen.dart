import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:online_exam/feature/printer/printing_screen.dart';

import '../printer/paper_submission_screen.dart';

class FaceRecognitionScreen extends StatefulWidget {
  final bool isSubmitting;

  const FaceRecognitionScreen({super.key, this.isSubmitting = false});

  @override
  State<FaceRecognitionScreen> createState() => _FaceRecognitionScreenState();
}

class _FaceRecognitionScreenState extends State<FaceRecognitionScreen>
    with SingleTickerProviderStateMixin {
  bool _scanning = false;
  bool _matched = false;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  // Checklist states
  bool _faceDetected = false;
  bool _livenessCheck = false;
  bool _identityMatch = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _pulseAnim = Tween<double>(begin: 1.0, end: 1.06).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  void _startDetection() {
    setState(() => _scanning = true);

    // Face Detected after 1s
    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      setState(() => _faceDetected = true);
    });

    // Liveness Check after 2s
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() => _livenessCheck = true);
    });

    // Identity Match after 3s → matched
    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      setState(() {
        _identityMatch = true;
        _matched = true;
      });
      _pulseController.stop();

      // Navigate after 1.2s based on flow
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => widget.isSubmitting
                ? const PaperSubmissionScreen()
                : const PrintingScreen(),
          ),
        );
      });
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff081B3B),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 70.w, vertical: 25.h),
          child: Column(
            children: [
              SizedBox(height: 20.h),

              // ── Title ──
              Text(
                'Face Recognition',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 100.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),

              SizedBox(height: 8.h),

              Text(
                'Look directly at the camera',
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 70.sp,
                ),
              ),

              SizedBox(height: 35.h),

              // ── Camera Card ──
              _CameraCard(
                scanning: _scanning,
                matched: _matched,
                pulseAnim: _pulseAnim,
              ),

              SizedBox(height: 22.h),

              // ── Checklist ──
              _ChecklistCard(
                faceDetected: _faceDetected,
                livenessCheck: _livenessCheck,
                identityMatch: _identityMatch,
              ),

              SizedBox(height: 18.h),

              // ── Tip Card ──
              _TipCard(),

              SizedBox(height: 28.h),

              // ── Button ──
              if (!_matched)
                SizedBox(
                  width: double.infinity,
                  height: 58.h,
                  child: ElevatedButton(
                    onPressed: _scanning ? null : _startDetection,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _scanning
                          ? const Color(0xff1E3A6E)
                          : const Color(0xff2F6BFF),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                    ),
                    child: Text(
                      _scanning ? 'Scanning...' : 'Start Face Detection',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 72.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

              if (_matched)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(vertical: 16.h),
                  decoration: BoxDecoration(
                    color: const Color(0xff0F2A1A),
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(color: const Color(0xff22C55E)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle_outline,
                          color: const Color(0xff22C55E), size: 60.sp),
                      SizedBox(width: 10.w),
                      Text(
                        'Face matched successfully!',
                        style: TextStyle(
                          color: const Color(0xff22C55E),
                          fontSize: 72.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

              SizedBox(height: 20.h),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// Camera Card
// ─────────────────────────────────────────
class _CameraCard extends StatelessWidget {
  final bool scanning;
  final bool matched;
  final Animation<double> pulseAnim;

  const _CameraCard({
    required this.scanning,
    required this.matched,
    required this.pulseAnim,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = matched
        ? const Color(0xff22C55E)
        : scanning
            ? const Color(0xff2F6BFF)
            : Colors.white24;

    final bgColor = matched
        ? const Color(0xff0F2A1A)
        : const Color(0xff2A3F61);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(50.w),
      decoration: BoxDecoration(
        color: const Color(0xff1A2A45),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        children: [
          // Face oval area
          AnimatedBuilder(
            animation: pulseAnim,
            builder: (context, child) {
              return Transform.scale(
                scale: scanning && !matched ? pulseAnim.value : 1.0,
                child: child,
              );
            },
            child: Container(
              width: 700.w,
              height: 800.w,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(56.r),
                border: Border.all(color: borderColor, width: 2),
              ),
              child: Center(
                child: matched
                    ? Icon(Icons.check_circle_outline,
                        color: const Color(0xff22C55E), size: 300.sp)
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Oval face guide
                          Container(
                            width: 200.w,
                            height: 280.w,
                            decoration: BoxDecoration(
                              border: Border.all(
                                  color: Colors.white38, width: 1.5),
                              borderRadius: BorderRadius.circular(120.r),
                            ),
                            child: Center(
                              child: Icon(
                                Icons.camera_alt_outlined,
                                color: Colors.white38,
                                size: 120.sp,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),

          SizedBox(height: 18.h),

          Text(
            matched
                ? 'Face matched successfully!'
                : 'Center your face in the oval guide',
            style: TextStyle(
              color: matched ? const Color(0xff22C55E) : Colors.white54,
              fontSize: 65.sp,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// Checklist Card
// ─────────────────────────────────────────
class _ChecklistCard extends StatelessWidget {
  final bool faceDetected;
  final bool livenessCheck;
  final bool identityMatch;

  const _ChecklistCard({
    required this.faceDetected,
    required this.livenessCheck,
    required this.identityMatch,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: const Color(0xff1A2A45),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'VERIFICATION  CHECKLIST',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 58.sp,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
          SizedBox(height: 14.h),
          _CheckItem(label: 'Face Detected', done: faceDetected),
          SizedBox(height: 10.h),
          _CheckItem(label: 'Liveness Check', done: livenessCheck),
          SizedBox(height: 10.h),
          _CheckItem(label: 'Identity Match', done: identityMatch),
        ],
      ),
    );
  }
}

class _CheckItem extends StatelessWidget {
  final String label;
  final bool done;

  const _CheckItem({required this.label, required this.done});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      child: Row(
        key: ValueKey(done),
        children: [
          Icon(
            done ? Icons.check_circle : Icons.radio_button_unchecked,
            color: done ? const Color(0xff22C55E) : Colors.white38,
            size: 55.sp,
          ),
          SizedBox(width: 10.w),
          Text(
            label,
            style: TextStyle(
              color: done ? const Color(0xff22C55E) : Colors.white60,
              fontSize: 65.sp,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// Tip Card
// ─────────────────────────────────────────
class _TipCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: const Color(0xff1A2A45),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.visibility_outlined,
              color: Colors.white38, size: 55.sp),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              'Ensure good lighting and remove glasses or face\ncoverings before scanning',
              style: TextStyle(
                color: Colors.white54,
                fontSize: 58.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
