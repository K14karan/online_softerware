import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../admitCard/candidate_details.dart';

class StartScanButton extends StatelessWidget {
  final bool isSubmitting;

  const StartScanButton({super.key, this.isSubmitting = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 0.9.sw,
      height: 58.h,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xff2F6BFF),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
        ),
        onPressed: () {
          // Navigator.push(
          //   context,
          //   MaterialPageRoute(
          //     builder: (_) =>
          //         CandidateDetailsScreen(isSubmitting: isSubmitting),
          //   ),
          // );
        },
        child: Text(
          "Start Scanning",
          style: TextStyle(
            color: Colors.white,
            fontSize: 75.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}