import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:online_exam/feature/admitCard/model/candidate_model.dart';
import 'package:online_exam/feature/fingerPrint/services/rd_service_helper.dart';
import 'package:online_exam/feature/printer/paper_submission_screen.dart';
import 'package:online_exam/feature/printer/printing_screen.dart';

import '../../core/services/voice_service.dart';

class IrisScanScreen extends StatefulWidget {
  final bool isSubmitting;
  final CandidateModel? candidate;

  const IrisScanScreen({super.key, this.isSubmitting = false, this.candidate});

  @override
  State<IrisScanScreen> createState() => _IrisScanScreenState();
}

class _IrisScanScreenState extends State<IrisScanScreen>
    with SingleTickerProviderStateMixin {
  bool _isScanning = false;
  bool _isSuccess = false;
  String? _errorMessage;
  String _statusMessage = "Initializing Mantra MIS100V2 RD Service...";
  String? _pidDataXml;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    VoiceService.instance.play(VoiceService.irisScan, owner: this);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startIrisCapture();
    });
  }

  @override
  void dispose() {
    VoiceService.instance.stop(owner: this);
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _startIrisCapture() async {
    if (_isScanning) return;

    setState(() {
      _isScanning = true;
      _isSuccess = false;
      _errorMessage = null;
      _statusMessage = "Scanner Active: Align eye in front of Device";
    });

    HapticFeedback.mediumImpact();

    await Future.delayed(const Duration(milliseconds: 300));

    if (!mounted) return;

    final RdServiceResult result = await RdServiceHelper.captureIris(
      format: '0',
      timeout: 10000,
    );

    if (!mounted) return;

    if (result.isSuccess) {
      HapticFeedback.heavyImpact();
      VoiceService.instance.stop(owner: this);
      setState(() {
        _isScanning = false;
        _isSuccess = true;
        _pidDataXml = result.rawXml;
        _statusMessage = "Iris Scan Authentication Successful";
      });

      debugPrint("Captured Iris PidData XML: $_pidDataXml");

      // Auto-navigate based on isSubmitting mode
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (!mounted) return;
        if (widget.isSubmitting) {
          // Direct Exam Exit / Paper Submission flow
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  PaperSubmissionScreen(candidate: widget.candidate),
            ),
          );
        } else {
          // Direct Exam Start / Paper Issuance flow
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => PrintingScreen(candidate: widget.candidate),
            ),
          );
        }
      });
    } else {
      HapticFeedback.vibrate();
      setState(() {
        _isScanning = false;
        _isSuccess = false;
        _errorMessage = result.errorMessage ?? result.errInfo;
        _statusMessage = result.errCode == 'RD_SERVICE_NOT_INSTALLED'
            ? "Mantra MIS100V2 RD Service app is not installed on this device"
            : "Iris Scan Failed (${result.errCode})";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final candidateName = widget.candidate?.name.isNotEmpty == true
        ? widget.candidate!.name
        : "Candidate";
    final rollNo = widget.candidate?.rollNo.isNotEmpty == true
        ? widget.candidate!.rollNo
        : "";

    return Scaffold(
      backgroundColor: const Color(0xff061731),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 40.w, vertical: 30.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(height: 20.h),

              // ── Candidate Profile Header Card ──
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xff13284C), Color(0xff0D1B36)],
                  ),
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 100.r,
                      backgroundColor: const Color(0xff2F6BFF),
                      backgroundImage: widget.candidate?.getImageProvider(),
                      child: widget.candidate?.getImageProvider() == null
                          ? const Icon(Icons.person, color: Colors.white)
                          : null,
                    ),
                    SizedBox(width: 86.w),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          candidateName,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 70.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          "Roll No: $rollNo",
                          style: TextStyle(
                            color: Colors.white60,
                            fontSize: 58.sp,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              SizedBox(height: 50.h),

              Text(
                "Align candidate eye in front of the Iris sensor lens for biometric verification",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60, fontSize: 54.sp),
              ),

              SizedBox(height: 60.h),

              // ── Animated Iris Sensor Card ──
              ScaleTransition(
                scale: _isScanning
                    ? _pulseAnimation
                    : const AlwaysStoppedAnimation(1.0),
                child: Container(
                  width: 520.w,
                  height: 520.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: _isSuccess
                          ? [
                              const Color(0xff22C55E).withValues(alpha: 0.3),
                              const Color(0xff061731),
                            ]
                          : _errorMessage != null
                          ? [
                              Colors.red.withValues(alpha: 0.3),
                              const Color(0xff061731),
                            ]
                          : [
                              const Color(0xff3B82F6).withValues(alpha: 0.3),
                              const Color(0xff061731),
                            ],
                    ),
                    border: Border.all(
                      color: _isSuccess
                          ? const Color(0xff22C55E)
                          : _errorMessage != null
                          ? Colors.red
                          : const Color(0xff3B82F6),
                      width: 4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color:
                            (_isSuccess
                                    ? const Color(0xff22C55E)
                                    : _errorMessage != null
                                    ? Colors.red
                                    : const Color(0xff3B82F6))
                                .withValues(alpha: 0.4),
                        blurRadius: 30,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      _isSuccess
                          ? Icons.check_circle_rounded
                          : _errorMessage != null
                          ? Icons.error_outline_rounded
                          : Icons.remove_red_eye_rounded,
                      size: 140.r,
                      color: _isSuccess
                          ? const Color(0xff22C55E)
                          : _errorMessage != null
                          ? Colors.red
                          : const Color(0xff60A5FA),
                    ),
                  ),
                ),
              ),

              SizedBox(height: 50.h),

              // ── Status Message Card ──
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
                decoration: BoxDecoration(
                  color: _isSuccess
                      ? const Color(0xff22C55E).withValues(alpha: 0.1)
                      : _errorMessage != null
                      ? Colors.red.withValues(alpha: 0.1)
                      : const Color(0xff3B82F6).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(
                    color: _isSuccess
                        ? const Color(0xff22C55E).withValues(alpha: 0.3)
                        : _errorMessage != null
                        ? Colors.red.withValues(alpha: 0.3)
                        : const Color(0xff3B82F6).withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  _statusMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _isSuccess
                        ? const Color(0xff22C55E)
                        : _errorMessage != null
                        ? Colors.redAccent
                        : const Color(0xff93C5FD),
                    fontSize: 44.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              if (_errorMessage != null) ...[
                SizedBox(height: 16.h),
                Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.red.shade300, fontSize: 38.sp),
                ),
              ],

              SizedBox(height: 50.h),

              // ── Action Buttons ──
              if (!_isScanning && !_isSuccess)
                ElevatedButton.icon(
                  onPressed: _startIrisCapture,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff2563EB),
                    padding: EdgeInsets.symmetric(
                      horizontal: 50.w,
                      vertical: 18.h,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30.r),
                    ),
                    elevation: 8,
                  ),
                  icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                  label: Text(
                    "Retry Iris Scan",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 48.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
