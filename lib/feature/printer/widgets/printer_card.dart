import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import 'exam_details_card.dart';
import 'printer_header.dart';
import 'printer_icon.dart';
import 'progress_section.dart';
import 'action_button.dart';

class PrinterCard extends StatelessWidget {
  final double progress;
  const PrinterCard({super.key, required this.progress});

  @override
  Widget build(BuildContext context) {


    return Container(
      width: 1800.w,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xff1E2A3D),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white30,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const PrinterHeader(),

          const SizedBox(height: 24),

          const PrinterIcon(),

          const SizedBox(height: 18),

           Text(
            "Processing Your Exam!",
            style: TextStyle(
              color: Colors.white,
              fontSize: 100.sp,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            "Printing your question paper,\nPlease wait...",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey.shade400,
              fontSize: 75.sp,
            ),
          ),

          const SizedBox(height: 30),

          ProgressSection(
            progress: progress,
            progressColor: Colors.blue,
          ),

           SizedBox(height: 20.sp),

          Text(
            "${(progress * 100).toInt()}%",
            style:  TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 120.sp,
            ),
          ),

           SizedBox(height: 68.sp),

          const ExamDetailsCard(
            completed: false,
          ),

           SizedBox(height: 28.sp),

          const ActionButton(
            completed: false,
          ),
        ],
      ),
    );
  }
}