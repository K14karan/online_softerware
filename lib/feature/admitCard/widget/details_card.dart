import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../core/constant/app_colors.dart';


class DetailCard extends StatelessWidget {
  final String title;
  final String value;

  const DetailCard({
    super.key,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style:  TextStyle(
              color: Colors.white60,
              fontSize: 65.sp,
            ),
          ),
           SizedBox(height: 6.sp),
          Text(
            value,
            style:  TextStyle(
              color: Colors.white,
              fontSize: 50.sp,
              fontWeight: FontWeight.w500,
            ),
          )
        ],
      ),
    );
  }
}