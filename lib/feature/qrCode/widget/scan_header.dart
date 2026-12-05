import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

class ScanHeader extends StatelessWidget {
  final bool isSubmitting;
  final VoidCallback? onToggleMode;

  const ScanHeader({super.key, this.isSubmitting = false, this.onToggleMode});

  @override
  Widget build(BuildContext context) {
    final title = isSubmitting
        ? "Submit Exam Paper"
        : "Admit Card Verification";
    final subtitle = isSubmitting
        ? "Scan QR code of Admit Card/ OMR Sheet to Verify & Submit Answer Sheet"
        : "Scan QR code of Admit Card on the Scanner Device to Issue Paper";
    final badgeText = isSubmitting
        ? "EXAM EXIT / SUBMISSION"
        : "EXAM ENTRY / ISSUANCE";
    final badgeColor = isSubmitting
        ? const Color(0xff10B981)
        : const Color(0xff3B82F6);

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Mode Indicator Badge
            Container(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(color: badgeColor.withValues(alpha: 0.6)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8.r,
                    height: 8.r,
                    decoration: BoxDecoration(
                      color: badgeColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    badgeText,
                    style: TextStyle(
                      color: badgeColor,
                      fontSize: 32.sp,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),

            // Top-right Toggle Button
            if (onToggleMode != null)
              GestureDetector(
                onTap: onToggleMode,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                  ),
                  decoration: BoxDecoration(
                    color: isSubmitting
                        ? const Color(0xff1E293B)
                        : const Color(0xff064E3B),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: isSubmitting
                          ? const Color(0xff60A5FA).withValues(alpha: 0.6)
                          : const Color(0xff10B981),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color:
                            (isSubmitting
                                    ? const Color(0xff3B82F6)
                                    : const Color(0xff10B981))
                                .withValues(alpha: 0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isSubmitting
                            ? Icons.arrow_back
                            : Icons.assignment_turned_in,
                        color: isSubmitting
                            ? const Color(0xff93C5FD)
                            : const Color(0xff34D399),
                        size: 16,
                      ),
                      SizedBox(width: 8.w),
                      Text(
                        isSubmitting ? "Back to Entry Mode" : "Submit Paper",
                        style: TextStyle(
                          color: isSubmitting
                              ? const Color(0xff93C5FD)
                              : Colors.white,
                          fontSize: 36.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),

        SizedBox(height: 24.h),

        // Main Title
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 100.sp,
            fontWeight: FontWeight.w700,
          ),
        ),

        SizedBox(height: 8.h),

        // Subtitle
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.teal,
            fontSize: 50.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
