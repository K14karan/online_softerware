import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

class ScanHeader extends StatelessWidget {
  const ScanHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          "Admit Card Verification",
          style: TextStyle(
            color: Colors.white,
            fontSize: 130.sp,
            fontWeight: FontWeight.w700,
          ),
        ),

        8.verticalSpace,

        Text(
          "Place Admit Card on the Scanner Device",
          style: TextStyle(
            color: Colors.white70,
            fontSize: 75.sp,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}