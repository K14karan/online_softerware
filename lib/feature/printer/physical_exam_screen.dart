import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:online_exam/feature/admit_scan/presentation/page/admit_scan_page.dart';

class PhysicalExamScreen extends StatelessWidget {
  const PhysicalExamScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff0B1120),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 54.w, vertical: 20.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // ── Top Status Bar ──
              _SessionStatusBar(),

              SizedBox(height: 36.h),

              // ── Document Icon ──
              _DocumentIcon(),

              SizedBox(height: 24.h),

              // ── Title ──
              Text(
                'Physical Exam Paper Issued',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 100.sp,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.3,
                ),
              ),

              SizedBox(height: 10.h),

              // ── Subtitle ──
              Text(
                'Please work on printed question paper',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey.shade400,
                  fontSize: 68.sp,
                ),
              ),

              SizedBox(height: 32.h),

              // ── Steps Card ──
              _StepsCard(),

              SizedBox(height: 20.h),

              // ── Warning Cards Row ──
              _WarningCardsRow(),

              SizedBox(height: 20.h),

              // ── Exam Details ──
              _ExamDetailsRow(),

              SizedBox(height: 28.h),

              // ── Submit Button ──
              _SubmitButton(),

              SizedBox(height: 12.h),

              Text(
                'Click this button only when you have completed your exam\nand are ready to submit your physical paper',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 55.sp,
                ),
              ),

              SizedBox(height: 24.h),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// Session Status Bar
// ─────────────────────────────────────────
class _SessionStatusBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
            color: Color(0xff22C55E),
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: 8.w),
        Text(
          'Exam session active – Complete your physical paper',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 65.sp,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────
// Document Icon with blue ring
// ─────────────────────────────────────────
class _DocumentIcon extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 300.w,
      height: 300.w,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: const Color(0xff2F6BFF),
          width: 2.5,
        ),
        color: const Color(0xff0F1E3A),
      ),
      child: Center(
        child: Icon(
          Icons.description_outlined,
          color: const Color(0xff4FA3FF),
          size: 156.w,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// Steps Card
// ─────────────────────────────────────────
class _StepsCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const steps = [
      _StepData(
        number: '1',
        title: 'Work on Physical Paper',
        subtitle: 'Use the printed question paper and OMR sheet provided to you',
      ),
      _StepData(
        number: '2',
        title: 'Complete Within Time Limit',
        subtitle:
            'You have 2 hours to complete the exam. Monitor the timer above',
      ),
      _StepData(
        number: '3',
        title: 'Submit Paper When Done',
        subtitle: 'Press the button below when you\'re ready to submit your paper',
      ),
    ];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: const Color(0xff111827),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: steps
            .map((step) => Padding(
                  padding: EdgeInsets.only(bottom: 18.h),
                  child: _StepItem(data: step),
                ))
            .toList(),
      ),
    );
  }
}

class _StepData {
  final String number;
  final String title;
  final String subtitle;

  const _StepData({
    required this.number,
    required this.title,
    required this.subtitle,
  });
}

class _StepItem extends StatelessWidget {
  final _StepData data;

  const _StepItem({required this.data});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          // Number badge
          Container(
            width: 80.w,
            height: 80.w,
            margin: EdgeInsets.only(top: 3),
            decoration: BoxDecoration(
              color: const Color(0xff2F6BFF),
              borderRadius: BorderRadius.circular(8.r),
            ),
            alignment: Alignment.center,
            child: Text(
              data.number,
              style: TextStyle(
                color: Colors.white,
                fontSize: 55.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          SizedBox(width: 44.w),

          // Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.title,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 72.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  data.subtitle,
                  style: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 60.sp,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// Warning Cards Row
// ─────────────────────────────────────────
class _WarningCardsRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _WarningCard(
            icon: Icons.info_outline,
            title: 'Do Not Leave',
            subtitle: 'Leaving the examination hall is prohibited',
            iconColor: const Color(0xffF59E0B),
            borderColor: const Color(0xffF59E0B).withValues(alpha: 0.3),
            bgColor: const Color(0xff1C1408),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: _WarningCard(
            icon: Icons.info_outline,
            title: 'No Devices',
            subtitle: 'Electronic devices are strictly prohibited',
            iconColor: const Color(0xffEF4444),
            borderColor: const Color(0xffEF4444).withValues(alpha: 0.3),
            bgColor: const Color(0xff1C0808),
          ),
        ),
      ],
    );
  }
}

class _WarningCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color iconColor;
  final Color borderColor;
  final Color bgColor;

  const _WarningCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.iconColor,
    required this.borderColor,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 16.w),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: iconColor,
                    fontSize: 62.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            subtitle,
            style: TextStyle(
              color: Colors.grey.shade400,
              fontSize: 55.sp,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// Exam Details Row (Questions / Marks / Duration)
// ─────────────────────────────────────────
class _ExamDetailsRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 18.h, horizontal: 12.w),
      decoration: BoxDecoration(
        color: const Color(0xff111827),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _DetailCell(label: 'Questions', value: '10'),
          _Divider(),
          _DetailCell(label: 'Total Marks', value: '20'),
          _Divider(),
          _DetailCell(label: 'Duration', value: '2 Hours'),
        ],
      ),
    );
  }
}

class _DetailCell extends StatelessWidget {
  final String label;
  final String value;

  const _DetailCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade400,
            fontSize: 60.sp,
          ),
        ),
        SizedBox(height: 6.h),
        Text(
          value,
          style: TextStyle(
            color: Colors.white,
            fontSize: 80.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 36.h,
      color: Colors.white12,
    );
  }
}

// ─────────────────────────────────────────
// Submit Button
// ─────────────────────────────────────────
class _SubmitButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 58.h,
      child: ElevatedButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const AdmitScanPage(isSubmitting: true),
            ),
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xff16A34A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.r),
          ),
          elevation: 4,
        ),
        child: Text(
          "I'm Ready to Submit Paper",
          style: TextStyle(
            color: Colors.white,
            fontSize: 75.sp,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
  }
}
