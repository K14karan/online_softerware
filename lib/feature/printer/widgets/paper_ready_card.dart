import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:online_exam/feature/printer/physical_exam_screen.dart';
import 'package:online_exam/feature/qrCode/presentation/qr_code_screen.dart';

import 'action_button.dart';
import 'exam_details_card.dart';
import 'paper_slot.dart';
import 'printer_header.dart';
import 'printer_icon.dart';
import 'progress_section.dart';

class PaperReadyCard extends StatelessWidget {
  const PaperReadyCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.all(10),
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xff1E2A3D),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white30,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 24),

          const PrinterHeader(
            title: "PAPER READY",
            dotColor: Colors.green,
          ),

           SizedBox(height: 20.sp),

          const PrinterIcon(),

           SizedBox(height: 20.sp),

           Text(
            "Question Paper Ready!",
            style: TextStyle(
              color: Colors.white,
              fontSize: 85.sp,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            "Please collect your paper from the slot below",
            style: TextStyle(
              color: Colors.grey.shade400,
              fontSize: 67.sp,
            ),
          ),

           SizedBox(height: 24.sp),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18.0),
            child: const ProgressSection(
              progress: 1,
              progressColor: Colors.green,
            ),
          ),

           SizedBox(height: 18.sp),

           Text(
            "100%",
            style: TextStyle(
              color: Colors.white,
              fontSize: 90.sp,
              fontWeight: FontWeight.bold,
            ),
          ),

           SizedBox(height: 22.sp),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: ExamDetailsCard(
              completed: true,
            ),
          ),

          const SizedBox(height: 20),

          const ActionButton(
            completed: true,
          ),

          const SizedBox(height: 24),

          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const QrCodeScreen(),
                ),
              );
            },
            child: const PaperSlot(),
          ),
        ],
      ),
    );
  }
}