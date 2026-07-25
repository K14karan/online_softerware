import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

class PrinterIcon extends StatelessWidget {
  const PrinterIcon({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 400.sp,
      height: 400.sp,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: const Color(0xff4FA3FF),
          width: 2,
        ),
      ),
      child:  Center(
        child: Icon(
          Icons.print_outlined,
          color: Color(0xff4FA3FF),
          size: 200.sp,
        ),
      ),
    );
  }
}