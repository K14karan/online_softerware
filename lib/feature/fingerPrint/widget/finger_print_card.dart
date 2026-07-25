import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

class FingerprintCard extends StatelessWidget {
  const FingerprintCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 0.9.sw,
      padding: EdgeInsets.symmetric(vertical: 45.h),
      decoration: BoxDecoration(
        color: const Color(0xff2A3F61),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        children: [
          Container(
            width: 500.w,
            height: 500.w,
            decoration: BoxDecoration(
              color: const Color(0xff4A5C78),
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(color: Colors.white30),
            ),
            child: Icon(
              Icons.fingerprint,
              size: 500.sp,
              color: Colors.white54,
            ),
          ),

          SizedBox(height: 20.h),

          Text(
            "Place thumb to begin scanning",
            style: TextStyle(
              color: Colors.white54,
              fontSize: 70.sp,
            ),
          ),
        ],
      ),
    );
  }
}