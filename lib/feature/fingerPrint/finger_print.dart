import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:online_exam/feature/admitCard/model/candidate_model.dart';
import 'package:online_exam/feature/face_recognition/face_recognition_screen.dart';
import 'package:online_exam/feature/fingerPrint/services/rd_service_helper.dart';
import 'package:online_exam/feature/fingerPrint/widget/finger_print_card.dart';

import '../../core/services/voice_service.dart';

class FingerprintScreen extends StatefulWidget {
  final bool isSubmitting;
  final CandidateModel? candidate;

  const FingerprintScreen({
    super.key,
    this.isSubmitting = false,
    this.candidate,
  });

  @override
  State<FingerprintScreen> createState() => _FingerprintScreenState();
}

class _FingerprintScreenState extends State<FingerprintScreen> {
  bool _isScanning = false;
  bool _isSuccess = false;
  String? _errorMessage;
  String _statusMessage = "Initializing Mantra RD Service...";
  String? _pidDataXml;

  @override
  void initState() {
    super.initState();
    VoiceService.instance.play(VoiceService.fingerprintScan, owner: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startFingerprintCapture();
    });
  }

  @override
  void dispose() {
    VoiceService.instance.stop(owner: this);
    super.dispose();
  }

  Future<void> _startFingerprintCapture() async {
    if (_isScanning) return;

    setState(() {
      _isScanning = true;
      _isSuccess = false;
      _errorMessage = null;
      _statusMessage = "Scanner Active: Place thumb on Mantra sensor...";
    });

    HapticFeedback.mediumImpact();

    await Future.delayed(const Duration(milliseconds: 300));

    if (!mounted) return;

    final RdServiceResult result = await RdServiceHelper.captureFingerprint(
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
        _statusMessage = "Fingerprint Authentication Successful";
      });

      debugPrint("Captured Fingerprint PidData XML: $_pidDataXml");

      // Auto-navigate to FaceRecognitionScreen after successful scan
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => FaceRecognitionScreen(
                isSubmitting: widget.isSubmitting,
                candidate: widget.candidate,
              ),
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
            ? "Mantra RD Service app is not installed on this device"
            : "Fingerprint Scan Failed (${result.errCode})";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff081B3B),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 40.w, vertical: 10.h),
          child: Column(
            children: [
              SizedBox(height: 5.h),

              // Page Title (Positioned at top for 100% visibility)
              Text(
                "Fingerprint Verification",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 75.sp,
                ),
              ),

              SizedBox(height: 4.h),

              Text(
                "Double Tap your Finger on Fingerprint Device",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xff00E5FF),
                  fontSize: 45.sp,
                  fontWeight: FontWeight.w500,
                ),
              ),

              // Candidate details badge at top if available
              if (widget.candidate != null) ...[
                SizedBox(height: 8.h),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 18.r,
                        backgroundColor: const Color(0xff2F6BFF),
                        backgroundImage: widget.candidate!.getImageProvider(),
                        child: widget.candidate!.getImageProvider() == null
                            ? Icon(Icons.person, color: Colors.white70, size: 24.sp)
                            : null,
                      ),
                      SizedBox(width: 8.w),
                      Text(
                        "${widget.candidate!.name} (${widget.candidate!.rollNo})",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 40.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              SizedBox(height: 12.h),

              // Scanner Card aligned at upper section so Mantra popup appears BELOW it
              FingerprintCard(
                isScanning: _isScanning,
                isSuccess: _isSuccess,
                errorMessage: _errorMessage,
                statusMessage: _statusMessage,
              ),

              SizedBox(height: 18.h),

              // If scan failed or needs retry, show Retry Scan button
              if (!_isScanning && !_isSuccess)
                SizedBox(
                  width: 0.9.sw,
                  height: 52.h,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff2F6BFF),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                    ),
                    onPressed: _startFingerprintCapture,
                    icon: Icon(Icons.refresh, color: Colors.white, size: 45.sp),
                    label: Text(
                      "Retry Fingerprint Scan",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 52.sp,
                        fontWeight: FontWeight.bold,
                      ),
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
