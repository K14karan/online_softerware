import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:online_exam/feature/admitCard/model/candidate_model.dart';
import 'package:online_exam/feature/printer/model/question_model.dart';
import 'package:online_exam/feature/printer/services/exam_generation_service.dart';
import 'package:online_exam/feature/printer/services/exam_print_service.dart';
import '../../core/services/voice_service.dart';
import '../qrCode/presentation/qr_code_screen.dart';

class PrintingScreen extends StatefulWidget {
  final CandidateModel? candidate;

  const PrintingScreen({super.key, this.candidate});

  @override
  State<PrintingScreen> createState() => _PrintingScreenState();
}

class _PrintingScreenState extends State<PrintingScreen> {
  final ExamGenerationService _generationService = ExamGenerationService();

  late CandidateModel _activeCandidate;
  CandidateExamSetModel? _currentExamSet;
  bool _isLoading = true;
  bool _isPrinting = false;
  Timer? _autoRedirectTimer;

  @override
  void initState() {
    super.initState();
    VoiceService.instance.play(VoiceService.printing, owner: this);
    _activeCandidate = widget.candidate ?? CandidateModel.defaultCandidate();
    _loadExamSet();
  }

  void _startAutoRedirectTimer() {
    _autoRedirectTimer?.cancel();
    _autoRedirectTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const QrCodeScreen()),
          (route) => false,
        );
      }
    });
  }

  @override
  void dispose() {
    VoiceService.instance.stop(owner: this);
    _autoRedirectTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadExamSet({bool forceNewSession = false}) async {
    setState(() => _isLoading = true);

    try {
      await _generationService.initializeExamSession(forceNew: forceNewSession);

      // Deterministically derive booklet set/seed from roll number digits
      final rollHash = _activeCandidate.rollNo.hashCode.abs();
      final candidateIndex = rollHash % 5;

      _currentExamSet = await _generationService.generateCandidateExamSet(
        candidate: _activeCandidate,
        candidateIndex: candidateIndex,
      );
    } catch (e) {
      debugPrint("Error generating exam set: $e");
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _printCurrentCandidatePaper() async {
    if (_currentExamSet == null) return;

    _autoRedirectTimer?.cancel();
    setState(() => _isPrinting = true);
    bool printSucceeded = false;
    try {
      await ExamPrintService.printCandidateExamPaper(examSet: _currentExamSet!);
      printSucceeded = true;
    } catch (e) {
      debugPrint("Print error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red.shade900,
            content: Text('Print Error: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPrinting = false);
        // 7-second auto-redirect ONLY triggers after printing is completed!
        if (printSucceeded) {
          _startAutoRedirectTimer();
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff061731),
      appBar: AppBar(
        backgroundColor: const Color(0xff0A1E3F),
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'Physical Question Paper Issuance',
          style: TextStyle(
            color: Colors.white,
            fontSize: 60.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          Container(
            margin: EdgeInsets.symmetric(vertical: 12.h, horizontal: 16.w),
            padding: EdgeInsets.symmetric(horizontal: 14.w),
            height: 45,
            decoration: BoxDecoration(
              color: const Color(0xff10B981).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(color: const Color(0xff10B981)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle,
                  color: Color(0xff10B981),
                  size: 14,
                ),
                SizedBox(width: 6.w),
                Text(
                  'Verified Candidate',
                  style: TextStyle(
                    color: const Color(0xff10B981),
                    fontSize: 30.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Color(0xff3B82F6)),
                  SizedBox(height: 16),
                  Text(
                    'Generating Candidate Question Paper & Serial Security...',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            )
          : SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 40.w, vertical: 20.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ── 1. Active Candidate Security & Serial Card ──
                    if (_currentExamSet != null)
                      _buildExamSetDetailsCard(_currentExamSet!),

                    SizedBox(height: 24.h),

                    // ── 2. Booklet Structure Breakdown ──
                    _buildBookletStructureCard(),

                    SizedBox(height: 30.h),

                    // ── 3. Print Action Button ──
                    _buildPrintActionButtons(),

                    SizedBox(height: 30.h),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildExamSetDetailsCard(CandidateExamSetModel examSet) {
    final c = examSet.candidate;

    return Container(
      padding: EdgeInsets.all(24.r),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xff13284C), Color(0xff0D1B36)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: const Color(0xff3B82F6).withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(10.r),
                    decoration: const BoxDecoration(
                      color: Color(0xff1E3A8A),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.name,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 64.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        "Roll No: ${c.rollNo}  |  ${c.category}  |  ${c.gender}",
                        style: TextStyle(
                          color: Colors.white60,
                          fontSize: 40.sp,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              // Serial Number Badge
              Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: const Color(0xffEF4444).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: const Color(0xffEF4444)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      "SYNCHRONIZED SERIAL NO",
                      style: TextStyle(
                        color: const Color(0xffFCA5A5),
                        fontSize: 28.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      examSet.serialNumber,
                      style: TextStyle(
                        color: const Color(0xffEF4444),
                        fontSize: 60.sp,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: 18.h),
          const Divider(color: Colors.white12),
          SizedBox(height: 12.h),

          // Details Grid
          Row(
            children: [
              // _buildDetailItem(
              //   label: "Booklet Code",
              //   value: examSet.bookletCode,
              //   icon: Icons.menu_book,
              //   valueColor: const Color(0xffF59E0B),
              // ),
              _buildDetailItem(
                label: "Total Questions",
                // value: "100 Questions",
                value: "10 Questions",
                icon: Icons.quiz,
                valueColor: const Color(0xff10B981),
              ),
              SizedBox(width: 10,),
              _buildDetailItem(
                label: "Subject",
                value: c.subject.isNotEmpty ? c.subject : "Physics & Chemistry",
                icon: Icons.assignment,
                valueColor: const Color(0xff60A5FA),
              ),
            ],
          ),

          SizedBox(height: 14.h),

          // // First 2 Questions Preview
          // Container(
          //   padding: EdgeInsets.all(14.r),
          //   decoration: BoxDecoration(
          //     color: Colors.black26,
          //     borderRadius: BorderRadius.circular(10.r),
          //     border: Border.all(color: Colors.white10),
          //   ),
          //   child: Column(
          //     crossAxisAlignment: CrossAxisAlignment.start,
          //     children: [
          //       Text(
          //         "Assigned Question Set Preview for ${c.name}:",
          //         style: TextStyle(
          //           color: Colors.white70,
          //           fontSize: 34.sp,
          //           fontWeight: FontWeight.bold,
          //         ),
          //       ),
          //
          //     ],
          //   ),
          // ),
        ],
      ),
    );
  }

  Widget _buildDetailItem({
    required String label,
    required String value,
    required IconData icon,
    required Color valueColor,
  }) {
    return Expanded(
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 4.w),
        padding: EdgeInsets.all(12.r),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: Colors.white60),
                SizedBox(width: 10.w),
                Text(
                  label,
                  style: TextStyle(color: Colors.white60, fontSize: 40.sp),
                ),
              ],
            ),
            SizedBox(height: 6.h),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: valueColor,
                fontSize: 40.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookletStructureCard() {
    return Container(
      padding: EdgeInsets.all(20.r),
      decoration: BoxDecoration(
        color: const Color(0xff0D1B36),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.layers, color: Color(0xff60A5FA), size: 18),
              SizedBox(width: 8.w),
              Text(
                'ATTACHED PAGES IN GENERATED PRINT BUNDLE',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 44.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: 14.h),
          _buildStructureRow(
            index: "1",
            // title: "Question Paper (Covers 100 MCQs)",
            title: "Question Paper (Covers 10 MCQs)",
            desc:
                "20 General Instructions on cover, shuffled sequence & Serial No on all pages.",
            color: const Color(0xff3B82F6),
          ),
          _buildStructureRow(
            index: "2",
            title: "PARIKSHA KAVACH OMR Sheet (Blank)",
            desc:
                "100-question bubble matrix with empty candidate boxes & Unique Security QR.",
            color: const Color(0xffFF1493),
          ),
          _buildStructureRow(
            index: "3",
            title: "4 Dedicated Rough Work Sheets",
            desc:
                "Each sheet watermarked 'SPACE FOR ROUGH WORK' with Candidate Serial Number stamped.",
            color: const Color(0xffF59E0B),
          ),
        ],
      ),
    );
  }

  Widget _buildStructureRow({
    required String index,
    required String title,
    required String desc,
    required Color color,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              shape: BoxShape.circle,
              border: Border.all(color: color),
            ),
            child: Center(
              child: Text(
                index,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 40.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  desc,
                  style: TextStyle(color: Colors.white60, fontSize: 32.sp),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrintActionButtons() {
    final candidateName = _currentExamSet?.candidate.name ?? "Candidate";

    return Column(
      children: [
        GestureDetector(
          onTap: _isPrinting ? null : _printCurrentCandidatePaper,
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: 20.h),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xff1D4ED8), Color(0xff3B82F6)],
              ),
              borderRadius: BorderRadius.circular(16.r),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xff3B82F6).withValues(alpha: 0.4),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Center(
              child: _isPrinting
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Generating PDF Booklet...',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.print_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                        SizedBox(width: 12.w),
                        Text(
                          "Print Complete Exam Paper for $candidateName",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 50.sp,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
