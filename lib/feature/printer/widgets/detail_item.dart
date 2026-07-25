import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

class DetailItem extends StatelessWidget {
  final String title;
  final bool completed;

  const DetailItem({super.key, required this.title, required this.completed});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(
            completed
                ? Icons.check_circle_outline
                : Icons.radio_button_unchecked,
            color: completed ? Colors.greenAccent : Colors.white54,
            size: 80.sp,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: TextStyle(color: Colors.white70, fontSize: 75.sp),
            ),
          ),
        ],
      ),
    );
  }
}
