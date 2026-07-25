import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:online_exam/feature/fingerPrint/widget/finger_print_card.dart';
import 'package:online_exam/feature/fingerPrint/widget/place_scan_card.dart';
import 'package:online_exam/feature/fingerPrint/widget/scan_card.dart';

class FingerprintScreen extends StatelessWidget {
  final bool isSubmitting;

  const FingerprintScreen({super.key, this.isSubmitting = false});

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

              Text(
                "Fingerprint Verification",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 100.sp,
                ),
              ),

              SizedBox(height: 8.h),

              Text(
                "Place your right thumb on the scanner",
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 60.sp,
                ),
              ),

              SizedBox(height: 35.h),

              const FingerprintCard(),

              SizedBox(height: 25.h),

              PlaceScanButton(isSubmitting: isSubmitting),
            ],
          ),
        ),
      ),
    );
  }
}