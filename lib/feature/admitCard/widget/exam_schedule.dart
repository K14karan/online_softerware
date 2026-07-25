import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../core/constant/app_colors.dart';


class ExamScheduleCard extends StatelessWidget {
  final String reporting;
  final String exam;

  const ExamScheduleCard({
    super.key,
    required this.reporting,
    required this.exam,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                 Text(
                  "REPORTING TIME",
                  style: TextStyle(color: Colors.white70,fontSize: 75.sp),
                ),
                const SizedBox(height: 8),
                Text(
                  reporting,
                  style:  TextStyle(
                    color: Colors.white,
                    fontSize: 60.sp,
                  ),
                )
              ],
            ),
          ),
          Container(
            height: 50,
            width: 1,
            color: Colors.white54,
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                 Text(
                  "EXAM TIMING",
                  style: TextStyle(color: Colors.white70,fontSize: 75.sp),
                ),
                const SizedBox(height: 8),
                Text(
                  exam,
                  style:  TextStyle(
                    color: Colors.white,
                    fontSize: 60.sp,
                  ),
                )
              ],
            ),
          )
        ],
      ),
    );
  }
}