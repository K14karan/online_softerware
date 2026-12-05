import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:online_exam/feature/admitCard/widget/coustome_button.dart';
import 'package:online_exam/feature/admitCard/widget/details_card.dart';
import 'package:online_exam/feature/admitCard/widget/exam_schedule.dart';
import 'package:online_exam/feature/fingerPrint/finger_print.dart';
import '../../core/constant/app_colors.dart';
import '../../core/services/voice_service.dart';
import 'model/candidate_model.dart';
import 'widget/profile_card.dart';
import 'dart:convert';
import 'dart:io';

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
    VoiceService.instance.play(VoiceService.verifyDetails, owner: this);
    loadCandidate();
  }

  @override
  void dispose() {
    VoiceService.instance.stop(owner: this);
    super.dispose();
  }

  Future<void> loadCandidate() async {
    await Future.delayed(const Duration(milliseconds: 400));

    String rawData = widget.qrData.trim();
    if ((rawData.startsWith('"') && rawData.endsWith('"')) ||
        (rawData.startsWith("'") && rawData.endsWith("'"))) {
      rawData = rawData.substring(1, rawData.length - 1).trim();
    }

    if (rawData.isNotEmpty) {
      // 1. Try direct JSON parsing
      try {
        final decoded = jsonDecode(rawData);
        if (decoded is Map) {
          candidate = CandidateModel.fromJson(
            Map<String, dynamic>.from(decoded),
          );
        }
      } catch (e) {
        debugPrint("QR Code is not direct JSON: $e");
      }

      // 2. If qrData is a URL, try query parameters or HTTP GET
      if (candidate == null &&
          (rawData.startsWith('http://') || rawData.startsWith('https://'))) {
        try {
          final uri = Uri.parse(rawData);
          if (uri.queryParameters.containsKey('data')) {
            final decoded = jsonDecode(uri.queryParameters['data']!);
            if (decoded is Map<String, dynamic>) {
              candidate = CandidateModel.fromJson(decoded);
            }
          } else if (uri.queryParameters.containsKey('name')) {
            candidate = CandidateModel.fromJson(uri.queryParameters);
          }

          // Try HTTP fetch if not extracted from query parameters
          if (candidate == null) {
            final client = HttpClient();
            client.connectionTimeout = const Duration(seconds: 3);
            final request = await client.getUrl(uri);
            final response = await request.close();
            if (response.statusCode == 200) {
              final responseBody = await response
                  .transform(utf8.decoder)
                  .join();
              final decoded = jsonDecode(responseBody);
              if (decoded is Map<String, dynamic>) {
                candidate = CandidateModel.fromJson(decoded);
              }
            }
          }
        } catch (e) {
          debugPrint("URL parsing/fetching failed: $e");
        }
      }
    }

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
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (candidate == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          automaticallyImplyLeading: false,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.qr_code_scanner,
                  color: Colors.amberAccent,
                  size: 70,
                ),
                const SizedBox(height: 16),
                Text(
                  "Invalid QR Code Data",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 80.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  "Scanned Data:\n${widget.qrData}",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 60.sp),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff2F6BFF),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
                  label: const Text(
                    "Scan Again",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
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
                  DetailCard(
                    title: "Father Name",
                    value: candidate!.fatherName,
                  ),
                  DetailCard(title: "Unique ID No", value: candidate!.contact),
                ],
              ),
              const SizedBox(height: 20),
              ExamScheduleCard(
                reporting: candidate!.reportingTime,
                exam: candidate!.examTime,
                // reporting: "7:30 AM",
                // exam: "9:00 AM - 10:00 PM",
              ),
              const SizedBox(height: 25),
              CustomButton(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => FingerprintScreen(
                        isSubmitting: widget.isSubmitting,
                        candidate: candidate,
                      ),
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
