import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

class PrinterHeader extends StatelessWidget {
  final String title;
  final Color dotColor;

  const PrinterHeader({
    super.key,
    this.title = "PRINTING DOCUMENT",
    this.dotColor = const Color(0xff4FA3FF),
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CircleAvatar(
          radius: 5,
          backgroundColor: dotColor,
        ),
         SizedBox(width: 25.sp),
        Text(
          title,
          style:  TextStyle(
            color: Colors.white70,
            fontSize: 80.sp,
              fontWeight: FontWeight.bold
          ),
        ),
      ],
    );
  }
}