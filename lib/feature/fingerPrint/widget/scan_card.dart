import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

class ScanStatusCard extends StatelessWidget {
  const ScanStatusCard({super.key});

  Widget item(String title) {
    return Expanded(
      child: Column(
        children: [
          Icon(
            Icons.fingerprint,
            color: Colors.white54,
            size: 400.sp,
          ),
          SizedBox(height: 8.h),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white54,
              fontSize: 60.sp,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 0.9.sw,
      padding: EdgeInsets.symmetric(vertical: 18.h),
      decoration: BoxDecoration(
        color: const Color(0xff2A3F61),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        children: [
          item("Right Thumb",),

          item("Left Thumb"),
        ],
      ),
    );
  }
}