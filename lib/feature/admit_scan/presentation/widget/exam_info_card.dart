import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

class ExamInfoCard extends StatelessWidget {
  const ExamInfoCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 0.9.sw,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: const Color(0xff32415D),
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: Colors.white24,
        ),
      ),
      child: Row(
        children: [

          Expanded(
            child: _Info(
              title: "Examination Session",
              value: "UPSC Civil Services Prelims 2026",
            ),
          ),

          SizedBox(width: 24.w),

          _Info(
            title: "Date",
            value: "04 Jun 2026",
          ),
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  final String title;
  final String value;

  const _Info({
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        Text(
          title,
          style: TextStyle(
            color: Colors.white54,
              fontSize: 75.sp,

          ),
        ),

        3.verticalSpace,

        Text(
          value,
          style: TextStyle(
            color: Colors.white,
            fontSize: 50.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}