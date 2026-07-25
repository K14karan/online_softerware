import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:online_exam/feature/admitCard/widget/coustome_button.dart';
import 'package:online_exam/feature/admitCard/widget/details_card.dart';
import 'package:online_exam/feature/admitCard/widget/exam_schedule.dart';
import 'package:online_exam/feature/fingerPrint/finger_print.dart';
import '../../core/constant/app_colors.dart';
import 'model/candidate_model.dart';
import 'widget/profile_card.dart';

class CandidateDetailsScreen extends StatelessWidget {
  final bool isSubmitting;
  final String qrData;
  CandidateDetailsScreen({super.key, this.isSubmitting = false, required this.qrData});

  final CandidateModel candidate = CandidateModel(
    image:
    "https://i.pravatar.cc/300",
    name: "Pankaj Kumar Bharti",
    rollNo: "0411026789",
    category: "OBC",
    gender: "Male",
    examination: "UPSC Civil Services Prelims 2026",
    subject: "General Studies Paper I & II",
    dob: "12 March 1998",
    centre: "Government Polytechnic College, Delhi",
    room: "Room 204 - Block B",
    contact: "+91 9876543210",
    reportingTime: "08:30 AM",
    examTime: "09:00 AM - 11:00 AM",
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
               Text(
                "Candidate Details",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 110.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
               SizedBox(height: 8.sp),
               Text(
                "Verify your details before proceeding",
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 80.sp
                ),
              ),
              const SizedBox(height: 25),
              ProfileCard(candidate: candidate),
              const SizedBox(height: 20),
              GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 15,
                mainAxisSpacing: 15,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 2.4,
                children: [
                  DetailCard(
                    title: "Examination",
                    value: candidate.examination,
                  ),
                  DetailCard(
                    title: "Subject",
                    value: candidate.subject,
                  ),
                  DetailCard(
                    title: "Date of Birth",
                    value: candidate.dob,
                  ),
                  DetailCard(
                    title: "Exam Centre",
                    value: candidate.centre,
                  ),
                  DetailCard(
                    title: "Room Allotted",
                    value: candidate.room,
                  ),
                  DetailCard(
                    title: "Contact",
                    value: candidate.contact,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ExamScheduleCard(
                reporting: candidate.reportingTime,
                exam: candidate.examTime,
              ),
              const SizedBox(height: 25),
              CustomButton(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => FingerprintScreen(isSubmitting: isSubmitting),
                    ),
                  );

                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}