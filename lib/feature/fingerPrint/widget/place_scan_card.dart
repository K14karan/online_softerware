import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../face_recognition/face_recognition_screen.dart';

class PlaceScanButton extends StatelessWidget {
  final bool isSubmitting;

  const PlaceScanButton({super.key, this.isSubmitting = false});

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
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  FaceRecognitionScreen(isSubmitting: isSubmitting),
            ),
          );
        },
        child: Text(
          "Place Finger to Scan",
          style: TextStyle(
            color: Colors.white,
            fontSize: 65.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}