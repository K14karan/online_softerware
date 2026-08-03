import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:online_exam/feature/admitCard/widget/coustome_button.dart';
import 'package:online_exam/feature/admitCard/widget/details_card.dart';
import 'package:online_exam/feature/admitCard/widget/exam_schedule.dart';
import 'package:online_exam/feature/fingerPrint/finger_print.dart';
import '../../core/constant/app_colors.dart';
import 'model/candidate_model.dart';
import 'widget/profile_card.dart';
import 'dart:convert';

class CandidateDetailsScreen extends StatefulWidget {
  final bool isSubmitting;
  final String qrData;
  const CandidateDetailsScreen({
    super.key,
    this.isSubmitting = false,
    required this.qrData,
  });

  @override
  State<CandidateDetailsScreen> createState() => _CandidateDetailsScreenState();
}

class _CandidateDetailsScreenState extends State<CandidateDetailsScreen> {
  bool isLoading = true;
  CandidateModel? candidate;

  @override
  void initState() {
    super.initState();
    loadCandidate();
  }

  Future<void> loadCandidate() async {
    await Future.delayed(const Duration(seconds: 1));

    try {
      if (widget.qrData.isNotEmpty) {
        final decoded = jsonDecode(widget.qrData);
        if (decoded is Map<String, dynamic>) {
          candidate = CandidateModel.fromJson(decoded);
        }
      }
    } catch (e) {
      debugPrint("QR Code is not JSON or parsing failed: $e");
    }

    // // Fallback if parsing fails or QR code contains raw text
    // candidate ??= CandidateModel(
    //   image: "https://via.placeholder.com/150",
    //   name: widget.qrData.isNotEmpty ? "Scanned Candidate" : "Rohit Sharma",
    //   rollNo: widget.qrData.isNotEmpty ? widget.qrData : "2405101234",
    //   category: "General",
    //   gender: "Male",
    //   examination: "B.Tech Entrance Exam 2026",
    //   subject: "Computer Science",
    //   dob: "15/08/2002",
    //   centre: "Delhi Exam Centre",
    //   room: "Room 102",
    //   contact: "+91 9876543210",
    //   reportingTime: "08:30 AM",
    //   examTime: "09:30 AM - 12:30 PM",
    // );

    debugPrint("QR Data: ${widget.qrData}");
    debugPrint("Candidate Loaded: ${candidate?.name}");

    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }
  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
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
                style: TextStyle(color: Colors.white70, fontSize: 80.sp),
              ),
              const SizedBox(height: 25),
              ProfileCard(candidate: candidate!),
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
                    value: candidate!.examination,
                  ),
                  DetailCard(title: "Subject", value: candidate!.subject),
                  DetailCard(title: "Date of Birth", value: candidate!.dob),
                  DetailCard(title: "Exam Centre", value: candidate!.centre),
                  DetailCard(title: "Room Allotted", value: candidate!.room),
                  DetailCard(title: "Contact", value: candidate!.contact),
                ],
              ),
              const SizedBox(height: 20),
              ExamScheduleCard(
                reporting: candidate!.reportingTime,
                exam: candidate!.examTime,
              ),
              const SizedBox(height: 25),
              CustomButton(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          FingerprintScreen(isSubmitting: widget.isSubmitting),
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
