import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import '../widget/exam_info_card.dart';
import '../widget/qr_scan_card.dart';
import '../widget/scan_header.dart';
import '../widget/start_scan_button.dart';

class AdmitScanPage extends StatelessWidget {
  final bool isSubmitting;

  const AdmitScanPage({super.key, this.isSubmitting = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff071B3B),
      body: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;

          final shouldExit = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text("Exit App"),
              content: const Text("Are you sure you want to close the app?"),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text("No"),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text("Yes"),
                ),
              ],
            ),
          );

          if (shouldExit == true) {
            SystemNavigator.pop();
          }
        },
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 30.h),
              child: Column(
                children: [
                  // for scanner header
                  const ScanHeader(),

                  30.verticalSpace,

                  QRScanCard(isSubmitting: isSubmitting),

                  20.verticalSpace,

                  const ExamInfoCard(),

                  30.verticalSpace,

                  // StartScanButton(isSubmitting: isSubmitting),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
