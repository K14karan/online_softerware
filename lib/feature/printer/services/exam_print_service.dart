import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:online_exam/feature/admitCard/model/candidate_model.dart';
import 'package:online_exam/feature/printer/model/question_model.dart';
import 'package:online_exam/feature/printer/services/exam_generation_service.dart';

class ExamPrintService {
  /// Loads the app logo from assets
  static Future<pw.MemoryImage?> _loadAppLogo() async {
    try {
      final ByteData logoData = await rootBundle.load('assets/appLogo.png');
      return pw.MemoryImage(logoData.buffer.asUint8List());
    } catch (e) {
      debugPrint("Error loading assets/appLogo.png: $e");
      try {
        final ByteData logoData = await rootBundle.load('assets/pariksha_kavach_logo.png');
        return pw.MemoryImage(logoData.buffer.asUint8List());
      } catch (e2) {
        debugPrint("Error loading assets/pariksha_kavach_logo.png: $e2");
        return null;
      }
    }
  }

  /// Loads the candidate's omrcode image from network (if available)
  static Future<pw.ImageProvider?> _loadOmrCodeImage(String? omrCodeUrl) async {
    if (omrCodeUrl == null || omrCodeUrl.trim().isEmpty) return null;
    try {
      return await networkImage(omrCodeUrl.trim());
    } catch (e) {
      debugPrint("Error loading candidate omrcode image: $e");
      return null;
    }
  }

  /// Loads the candidate's photo, which may be a URL or a Base64 string
  static Future<pw.ImageProvider?> _loadCandidatePhoto(String image) async {
    final src = image.trim();
    if (src.isEmpty) return null;
    try {
      if (src.startsWith('http://') || src.startsWith('https://')) {
        return await networkImage(src);
      }
      final b64 = (src.contains(',') ? src.split(',').last : src)
          .replaceAll(RegExp(r'\s+'), '');
      final bytes = base64Decode(b64);
      if (bytes.isEmpty) return null;
      return pw.MemoryImage(bytes);
    } catch (e) {
      debugPrint("Error loading candidate photo: $e");
      return null;
    }
  }

  /// Generates the complete dynamic PDF booklet for a specific candidate and opens print dialog
  static Future<void> printCandidateExamPaper({
    required CandidateExamSetModel examSet,
  }) async {
    final pdf = await generateCandidatePdf(examSet);

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Exam_Paper_${examSet.candidate.rollNo}_${examSet.serialNumber}',
    );
  }

  /// Generates the standalone PARIKSHA KAVACH OMR Sheet document
  static Future<pw.Document> generateStandaloneOmrPdf({
    required CandidateExamSetModel examSet,
  }) async {
    final logoImage = await _loadAppLogo();
    final omrCodeImage = await _loadOmrCodeImage(examSet.candidate.omrcode);
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        build: (pw.Context ctx) => _buildParikshaKavachOmrSheet(
          candidate: examSet.candidate,
          serialNo: examSet.serialNumber,
          bookletCode: examSet.bookletCode,
          logoImage: logoImage,
          omrCodeImage: omrCodeImage,
        ),
      ),
    );
    return pdf;
  }

  /// Generates and prints standalone PARIKSHA KAVACH OMR Sheet (blank for candidate fill-in)
  static Future<void> printStandaloneOmrSheet({
    required CandidateExamSetModel examSet,
  }) async {
    final pdf = await generateStandaloneOmrPdf(examSet: examSet);

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'OMR_Sheet_${examSet.candidate.rollNo}_${examSet.serialNumber}',
    );
  }

  /// Convenience / backward-compatible method
  static Future<void> printExamPaper([BuildContext? context]) async {
    final generationService = ExamGenerationService();
    final demoCandidate = ExamGenerationService.getDemoCandidates().first;
    final examSet = await generationService.generateCandidateExamSet(
      candidate: demoCandidate,
      candidateIndex: 0,
    );
    await printCandidateExamPaper(examSet: examSet);
  }

  /// Builds the complete multi-page document:
  /// 1. OMR Sheet (front of sheet 1) with a blank page as its back
  ///    (sheet 1's reverse side, in duplex printing)
  /// 2. Question Paper (Cover + 100 Questions with dynamic Header/Footer)
  /// 3. 4 Watermarked Rough Sheets with synchronized Serial Number
  static Future<pw.Document> generateCandidatePdf(
    CandidateExamSetModel examSet,
  ) async {
    final logoImage = await _loadAppLogo();
    final omrCodeImage = await _loadOmrCodeImage(examSet.candidate.omrcode);
    final photoImage = await _loadCandidatePhoto(examSet.candidate.image);
    final pdf = pw.Document();

    final candidate = examSet.candidate;
    final serialNo = examSet.serialNumber;
    final bookletCode = examSet.bookletCode;

    // ─────────────────────────────────────────────────────────────
    // 1. ATTACHED PARIKSHA KAVACH OMR SHEET (Blank for student fill-in)
    //    Always the very first page, so it always lands on sheet 1's
    //    front in duplex printing — nothing else ever shares this sheet.
    // ─────────────────────────────────────────────────────────────
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        build: (pw.Context ctx) => _buildParikshaKavachOmrSheet(
          candidate: candidate,
          serialNo: serialNo,
          bookletCode: bookletCode,
          logoImage: logoImage,
          omrCodeImage: omrCodeImage,
        ),
      ),
    );

    // ─────────────────────────────────────────────────────────────
    // 2. BLANK PAGE — back of the OMR sheet (sheet 1's reverse side)
    //    stays empty in duplex printing.

    // pdf.addPage(
    //   pw.Page(
    //     pageFormat: PdfPageFormat.a4,
    //     build: (pw.Context ctx) => pw.SizedBox.expand(),
    //   ),
    // );

    // ─────────────────────────────────────────────────────────────
    // 3. QUESTION PAGES (100 Questions) — always starts on a fresh
    //    sheet's front, since the instructions page above it is page 2
    //    (an even/back page), making this page 3 (odd/front).
    // ─────────────────────────────────────────────────────────────
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 28, vertical: 28),
        header: (pw.Context ctx) => _buildPageHeader(
          candidateName: candidate.name,
          rollNo: candidate.rollNo,
          serialNo: serialNo,
          bookletCode: bookletCode,
          pageNumber: ctx.pageNumber,
          totalPages: ctx.pagesCount,
        ),
        footer: (pw.Context ctx) => _buildPageFooter(
          serialNo: serialNo,
          pageNumber: ctx.pageNumber,
          totalPages: ctx.pagesCount,
        ),
        // build: (pw.Context ctx) => [
        //   // Examination Banner on Page 1
        //   _buildCoverBanner(candidate, serialNo, bookletCode),
        //   pw.SizedBox(height: 14),
        //
        //   pw.Divider(color: PdfColors.blueGrey800, thickness: 1.5),
        //   pw.Center(
        //     child: pw.Text(
        //       // 'QUESTION PAPER - 100 QUESTIONS (4 SECTIONS)',
        //       'QUESTION PAPER - 10 QUESTIONS',
        //       style: pw.TextStyle(
        //         fontSize: 11,
        //         fontWeight: pw.FontWeight.bold,
        //         letterSpacing: 0.5,
        //       ),
        //     ),
        //   ),
        //   pw.Divider(color: PdfColors.blueGrey800, thickness: 1.5),
        //   pw.SizedBox(height: 10),
        //
        //   // 100 Questions in compact 2-column or list view
        //   ..._build100Questions(examSet.questions),
        // ],
        build: (pw.Context ctx) => [
          // Examination Banner on Page 1
          _buildCoverBanner(candidate, serialNo, bookletCode),
          pw.SizedBox(height: 6),

          // 👉 Instructions Box add kiya:
          _buildInstructionsBox(),
          pw.SizedBox(height: 6),

          pw.Divider(color: PdfColors.blueGrey800, thickness: 1.5),
          pw.Center(
            child: pw.Text(
              'QUESTION PAPER - 10 QUESTIONS',
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ),
          pw.Divider(color: PdfColors.blueGrey800, thickness: 1.5),
          pw.SizedBox(height: 6),

          // 10 Questions
          ..._build100Questions(examSet.questions),
        ],
      ),
    );

    // ─────────────────────────────────────────────────────────────
    // 4. DEDICATED ROUGH WORK SHEETS (4 total)
    // ─────────────────────────────────────────────────────────────
    for (int roughIndex = 1; roughIndex <= 1; roughIndex++) {
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(28),
          build: (pw.Context ctx) => _buildRoughSheet(
            sheetNumber: roughIndex,
            // totalSheets: 4,
            totalSheets: 1,
            candidate: candidate,
            serialNo: serialNo,
          ),
        ),
      );
    }

    // ─────────────────────────────────────────────────────────────
    // 5. ANSWER SHEET (assets/answerSheet.jpeg) — last page, after the
    //    rough sheets. Printed blank for the candidate to fill in.
    // ─────────────────────────────────────────────────────────────
    try {
      final ByteData sheetData = await rootBundle.load('assets/answerSheet.jpeg');
      final answerSheetImage = pw.MemoryImage(sheetData.buffer.asUint8List());
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.zero,
          build: (pw.Context ctx) => pw.SizedBox.expand(
            child: pw.Image(answerSheetImage, fit: pw.BoxFit.fill),
          ),
        ),
      );
    } catch (e) {
      debugPrint("Error loading assets/answerSheet.jpeg: $e");
    }

    // ─────────────────────────────────────────────────────────────
    // 6. CANDIDATE VERIFICATION PAGE — photo + scannable QR holding
    //    all candidate details. Last page so duplex order is untouched.
    // ─────────────────────────────────────────────────────────────
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (pw.Context ctx) => _buildCandidateQrPage(
          candidate: candidate,
          serialNo: serialNo,
          bookletCode: bookletCode,
          photoImage: photoImage,
        ),
      ),
    );

    return pdf;
  }

  // ── Candidate verification page: photo, key details and QR ──
  static pw.Widget _buildCandidateQrPage({
    required CandidateModel candidate,
    required String serialNo,
    required String bookletCode,
    pw.ImageProvider? photoImage,
  }) {
    final qrData = jsonEncode({
      'name': candidate.name,
      'rollNo': candidate.rollNo,
      'fatherName': candidate.fatherName,
      'dob': candidate.dob,
      'category': candidate.category,
      'gender': candidate.gender,
      'examination': candidate.examination,
      'subject': candidate.subject,
      'centre': candidate.centre,
      'room': candidate.room,
      'contact': candidate.contact,
      'reportingTime': candidate.reportingTime,
      'examTime': candidate.examTime,
      'serialNo': serialNo,
      'bookletCode': bookletCode,
      if (candidate.image.trim().startsWith('http')) 'image': candidate.image.trim(),
    });

    pw.Widget row(String label, String value) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 2),
          child: pw.Row(
            children: [
              pw.SizedBox(
                width: 110,
                child: pw.Text(
                  label,
                  style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
                ),
              ),
              pw.Expanded(
                child: pw.Text(value.isEmpty ? '-' : value,
                    style: const pw.TextStyle(fontSize: 11)),
              ),
            ],
          ),
        );

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Text(
          'CANDIDATE VERIFICATION',
          style: pw.TextStyle(
            fontSize: 18,
            fontWeight: pw.FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text('Serial No: $serialNo', style: const pw.TextStyle(fontSize: 11)),
        pw.Divider(thickness: 1.5),
        pw.SizedBox(height: 16),
        pw.Container(
          width: 120,
          height: 150,
          decoration: pw.BoxDecoration(border: pw.Border.all(width: 1.2)),
          child: photoImage != null
              ? pw.Image(photoImage, fit: pw.BoxFit.cover)
              : pw.Center(
                  child: pw.Text('PHOTO', style: const pw.TextStyle(fontSize: 10)),
                ),
        ),
        pw.SizedBox(height: 16),
        pw.Container(
          width: 380,
          child: pw.Column(
            children: [
              row('Name', candidate.name),
              row('Roll No', candidate.rollNo),
              row("Father's Name", candidate.fatherName),
              row('Date of Birth', candidate.dob),
              row('Category', candidate.category),
              row('Gender', candidate.gender),
              row('Examination', candidate.examination),
              row('Subject', candidate.subject),
              row('Centre', candidate.centre),
              row('Room', candidate.room),
              row('Exam Time', candidate.examTime),
            ],
          ),
        ),
        pw.SizedBox(height: 24),
        pw.BarcodeWidget(
          barcode: pw.Barcode.qrCode(),
          data: qrData,
          width: 200,
          height: 200,
        ),
        pw.SizedBox(height: 8),
        pw.Text(
          'Scan to verify candidate details',
          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
        ),
      ],
    );
  }

  // ── Header on every question page ──
  static pw.Widget _buildPageHeader({
    required String candidateName,
    required String rollNo,
    required String serialNo,
    required String bookletCode,
    required int pageNumber,
    required int totalPages,
  }) {

    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 10),
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.blueGrey800, width: 1),
        color: PdfColors.blueGrey50,
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Roll No: $rollNo | Name: $candidateName',
            style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
          ),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: pw.BoxDecoration(
              color: PdfColors.blueGrey900,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(2)),
            ),
            child: pw.Text(
              'SERIAL NO: ${serialNo.replaceFirst('OMR', 'QP')}',
              style: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
            ),
          ),
          pw.Text(
            // 'BOOKLET: $bookletCode',
             'APM Serial No: $apmNumber',
            style: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.red800,
            ),
          ),
        ],
      ),
    );
  }

  // ── Footer on every page ──
  static pw.Widget _buildPageFooter({
    required String serialNo,
    required int pageNumber,
    required int totalPages,
  }) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 8),
      padding: const pw.EdgeInsets.only(top: 4),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey400, width: 0.5),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Candidate Sign: ________________',
            style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
          ),
          pw.Text(
            'Security Sl No: $serialNo',
            style: pw.TextStyle(
              fontSize: 7.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blueGrey700,
            ),
          ),
          pw.Text(
            'Invigilator Sign: ________________',
            style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
          ),
        ],
      ),
    );
  }

  // ── Cover Banner on Page 1 ──
  static pw.Widget _buildCoverBanner(
    dynamic candidate,
    String serialNo,
    String bookletCode,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.blueGrey900, width: 1.5),
        color: PdfColors.blueGrey900,
      ),
      child: pw.Column(
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Bhartiya Parikshaa Products',
                    style: pw.TextStyle(
                      fontSize: 13,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    'Subject: ${candidate.subject}',
                    style: const pw.TextStyle(
                      fontSize: 8.5,
                      color: PdfColors.blueGrey100,
                    ),
                  ),
                ],
              ),
              // pw.Container(
              //   padding: const pw.EdgeInsets.symmetric(
              //     horizontal: 8,
              //     vertical: 4,
              //   ),
              //   decoration: pw.BoxDecoration(
              //     color: PdfColors.white,
              //     border: pw.Border.all(color: PdfColors.amber800, width: 1),
              //   ),
              //   child: pw.Column(
              //     children: [
              //       pw.Text(
              //         'BOOKLET CODE',
              //         style: const pw.TextStyle(
              //           fontSize: 7,
              //           color: PdfColors.grey800,
              //         ),
              //       ),
              //       pw.Text(
              //         bookletCode,
              //         style: pw.TextStyle(
              //           fontSize: 14,
              //           fontWeight: pw.FontWeight.bold,
              //           color: PdfColors.red800,
              //         ),
              //       ),
              //     ],
              //   ),
              // ),
            ],
          ),
          pw.SizedBox(height: 6),
          pw.Container(
            padding: const pw.EdgeInsets.all(6),
            decoration: const pw.BoxDecoration(color: PdfColors.white),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Candidate: ${candidate.name}',
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  'Roll No: ${candidate.rollNo}',
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  'Centre: ${candidate.centre}',
                  style: const pw.TextStyle(fontSize: 8),
                ),
                pw.Text(
                  // 'Total Qs: 100 | Marks: 100',
                  'Total Qs: 10 | Marks: 10',
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Instructions Box ──
  static pw.Widget _buildInstructionsBox() {
    final List<String> instructions = [
      'The question paper consists of 100 Multiple Choice Questions (MCQs) divided into four sections: Mathematics - 25, Reasoning - 25, General Studies - 25, and English - 25.',
      'All questions are NOT compulsory.',
      'Each question has four options, out of which only one option is correct.',
      'Each question carries 1 mark. The maximum marks are 100.',
      'The total time allowed for the examination is 60 minutes.',
      'There is negative marking of 1/3 mark for every wrong answer.',
      'Candidates must carefully read each question and all the options before marking their answer.',
      'Answers must be marked only on the prescribed OMR/Answer Sheet using the specified ball-point pen.',
      'Candidates must completely darken the appropriate circle corresponding to their chosen answer. Do not use ticks, crosses, partial marks, or multiple markings.',
      'More than one answer marked for a question will be treated as incorrect.',
      'Do not make any unnecessary marks, signatures, or writings on the OMR/Answer Sheet except where specifically instructed.',
      'Candidates must ensure that their Seat Number and Hall Code are correctly filled and bubbled on the OMR/Answer Sheet.',
      'Do not fold, tear, staple, or damage the OMR/Answer Sheet.',
      'Calculators, mobile phones, smart watches, electronic gadgets, books, notes, or any other unauthorized material are not permitted inside the examination hall.',
      'Candidates must follow all instructions given by the Invigilator/Examination Authority during the examination.',
      'Candidates should remain seated until the examination is over and must hand over the OMR/Answer Sheet to the Invigilator before leaving the examination hall.',
      'In case of any discrepancy or ambiguity in the question paper, candidates should immediately bring it to the notice of the Invigilator.',
      'No request for change of answer after submission will be entertained.',
      'Candidates are advised to manage their time wisely and attempt the questions within the prescribed examination time.',
      'The decision of the Examination Authority shall be final in all matters relating to the examination.',
    ];

    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: pw.BoxDecoration(
        color: PdfColors.amber50,
        border: pw.Border.all(color: PdfColors.amber800, width: 0.9),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'GENERAL INSTRUCTIONS',
                style: pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.amber900,
                  letterSpacing: 0.5,
                ),
              ),
              pw.Text(
                'Total Qs: 100  |  Time: 60 Mins  |  Negative Marking: 1/3',
                style: pw.TextStyle(
                  fontSize: 6.8,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blueGrey800,
                ),
              ),
            ],
          ),
          pw.Divider(color: PdfColors.amber700, thickness: 0.6, height: 4),
          pw.SizedBox(height: 2),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Column 1: Instructions 1 to 10
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: List.generate(11, (index) {
                    return pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 2),
                      child: pw.Row(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.SizedBox(
                            width: 20,
                            child: pw.Text(
                              '${index + 1}.',
                              style: pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.black,
                              ),
                            ),
                          ),
                          pw.Expanded(
                            child: pw.Text(
                              instructions[index],
                              style: const pw.TextStyle(
                                fontSize: 14,
                                height: 1.15,
                                color: PdfColors.black,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
              pw.SizedBox(width: 15),
              // Column 2: Instructions 11 to 20
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: List.generate(9, (index) {
                    final actualIndex = index + 11;
                    return pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 2),
                      child: pw.Row(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.SizedBox(
                            width: 20,
                            child: pw.Text(
                              '${actualIndex + 1}.',
                              style: pw.TextStyle(
                                fontSize: 14,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.black,
                              ),
                            ),
                          ),
                          pw.Expanded(
                            child: pw.Text(
                              instructions[actualIndex],
                              style: const pw.TextStyle(
                                fontSize: 14,
                                height: 1.15,
                                color: PdfColors.black,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── 100 Questions Layout ──
  static List<pw.Widget> _build100Questions(List<QuestionModel> questions) {
    return questions.asMap().entries.map((entry) {
      final qIndex = entry.key + 1;
      final q = entry.value;

      return pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 8),
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
          color: (qIndex % 2 == 0) ? PdfColors.grey100 : PdfColors.white,
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Container(
                  width: 24,
                  child: pw.Text(
                    'Q$qIndex.',
                    style: pw.TextStyle(
                      fontSize: 8.5,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blueGrey900,
                    ),
                  ),
                ),
                pw.Expanded(
                  child: pw.Text(
                    q.questionText,
                    style: pw.TextStyle(
                      fontSize: 8.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.Text(
                  '[${q.subject}]',
                  style: const pw.TextStyle(
                    fontSize: 7,
                    color: PdfColors.grey600,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 4),
            // Options in 2x2 grid
            pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Text(
                    '(A) ${q.options.isNotEmpty ? q.options[0] : ""}',
                    style: const pw.TextStyle(fontSize: 7.8),
                  ),
                ),
                pw.Expanded(
                  child: pw.Text(
                    '(B) ${q.options.length > 1 ? q.options[1] : ""}',
                    style: const pw.TextStyle(fontSize: 7.8),
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 2),
            pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Text(
                    '(C) ${q.options.length > 2 ? q.options[2] : ""}',
                    style: const pw.TextStyle(fontSize: 7.8),
                  ),
                ),
                pw.Expanded(
                  child: pw.Text(
                    '(D) ${q.options.length > 3 ? q.options[3] : ""}',
                    style: const pw.TextStyle(fontSize: 7.8),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }).toList();
  }

  // ─────────────────────────────────────────────────────────────
  // PARIKSHA KAVACH - OMR ANSWER SHEET (Exact Visual Replicate)
  // All fields, grids, and bubbles left blank for student to fill.
  // ─────────────────────────────────────────────────────────────
  static pw.Widget _buildParikshaKavachOmrSheet({
    required dynamic candidate,
    required String serialNo,
    required String bookletCode,
    pw.MemoryImage? logoImage,
    pw.ImageProvider? omrCodeImage,
  }) {
    final pinkTheme = PdfColor.fromHex('#FF1493');
    final navyBlue = PdfColor.fromHex('#0A2540');
    final orangeTheme = PdfColor.fromHex('#E65100');
    final borderPink = PdfColor.fromHex('#FF1493');

    String rollNo = '';
    String candidateName = '';
    if (candidate != null) {
      try {
        rollNo = (candidate.rollNo ?? '').toString();
        candidateName = (candidate.name ?? '').toString().toUpperCase();
      } catch (_) {
        rollNo = '';
        candidateName = '';
      }
    }

    return pw.Container(
      color: PdfColors.white,
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          // Left Timing Track with Corner Squares
          pw.Container(
            width: 8,
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Container(width: 10, height: 10, color: PdfColors.black),
                ...List.generate(32, (_) => pw.Container(width: 4, height: 4, color: PdfColors.black)),
                pw.Container(width: 10, height: 10, color: PdfColors.black),
              ],
            ),
          ),
          pw.SizedBox(width: 6),

          // Main Sheet Body
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                // 1. Header (App Logo + Pariksha Kavach Title + Candidate Name on Left + Unique OMR Sheet Number on Right)
                _buildOmrHeader(
                  navyBlue: navyBlue,
                  orangeTheme: orangeTheme,
                  pinkTheme: pinkTheme,
                  borderPink: borderPink,
                  serialNo: serialNo,
                  candidateName: candidateName,
                  apmNumber: apmNumber,
                  logoImage: logoImage,
                ),
                pw.SizedBox(height: 3),

                // 2. Exam Meta Row (Name of Exam, Date, Shift)
                _buildOmrMetaRow(pinkTheme),
                pw.SizedBox(height: 5),

                // 3. Top Candidate Information Section (Boxes blank for student fill-in)
                _buildOmrCandidateSection(
                  pinkTheme: pinkTheme,
                  borderPink: borderPink,
                  serialNo: serialNo,
                  rollNo: rollNo,
                  omrCodeImage: omrCodeImage,
                ),
                pw.SizedBox(height: 5),

                // 4. Bottom 100 Questions OMR Matrix & Instructions
                pw.Expanded(
                  child: _buildOmrQuestionsAndInstructions(
                    pinkTheme: pinkTheme,
                    borderPink: borderPink,
                  ),
                ),

                pw.SizedBox(height: 3),

                // Bottom Timing Track Sync Marks (■ ■ ■ ■)
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.center,
                  children: [
                    pw.Container(width: 8, height: 8, color: PdfColors.black),
                    pw.SizedBox(width: 6),
                    pw.Container(width: 8, height: 8, color: PdfColors.black),
                    pw.SizedBox(width: 6),
                    pw.Container(width: 8, height: 8, color: PdfColors.black),
                    pw.SizedBox(width: 6),
                    pw.Container(width: 8, height: 8, color: PdfColors.black),
                  ],
                ),
              ],
            ),
          ),

          pw.SizedBox(width: 6),

          // Right Timing Track with Corner Squares
          pw.Container(
            width: 8,
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Container(width: 10, height: 10, color: PdfColors.black),
                ...List.generate(32, (_) => pw.Container(width: 4, height: 4, color: PdfColors.black)),
                pw.Container(width: 10, height: 10, color: PdfColors.black),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // APM / APN Machine Serial Number — same for every candidate
  static const String apmNumber = '001';

  // ── Header (App Logo + PARIKSHA KAVACH Branding + OMR SHEET Title + Unique OMR Sheet Number & APN) ──
  static pw.Widget _buildOmrHeader({
    required PdfColor navyBlue,
    required PdfColor orangeTheme,
    required PdfColor pinkTheme,
    required PdfColor borderPink,
    required String serialNo,
    required String candidateName,
    String apmNumber = '001',
    pw.MemoryImage? logoImage,
  }) {
    return pw.Column(
      children: [
        // Top Row: Centered PARIKSHA KAVACH Branding with Candidate Name on Left & Unique OMR Sheet Number on Right
        pw.Stack(
          alignment: pw.Alignment.center,
          children: [
            // Left: Candidate Name Box (Auto-generated from Admit Card)
            pw.Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: pw.Center(
                child: pw.Container(
                  constraints: const pw.BoxConstraints(maxWidth: 125),
                  padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: borderPink, width: 0.8),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(2)),
                  ),
                  child: pw.Column(
                    mainAxisSize: pw.MainAxisSize.min,
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text(
                        'CANDIDATE NAME',
                        style: pw.TextStyle(
                          fontSize: 5,
                          fontWeight: pw.FontWeight.bold,
                          color: pinkTheme,
                        ),
                      ),
                      pw.SizedBox(height: 1.5),
                      pw.Text(
                        candidateName.isNotEmpty ? candidateName : 'CANDIDATE',
                        maxLines: 1,
                        style: pw.TextStyle(
                          fontSize: 7,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.black,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Centered Typography & Logo: PARIKSHA KAVACH + SECURING EVERY EXAM
            pw.Center(
              child: pw.Row(
                mainAxisSize: pw.MainAxisSize.min,
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  // Shield Logo Box (assets/appLogo.png)
                  if (logoImage != null)
                    pw.Container(
                      width: 32,
                      height: 32,
                      margin: const pw.EdgeInsets.only(right: 10),
                      child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                    ),

                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.RichText(
                        text: pw.TextSpan(
                          children: [
                            pw.TextSpan(
                              text: 'PARIKSHA ',
                              style: pw.TextStyle(
                                fontSize: 20,
                                fontWeight: pw.FontWeight.bold,
                                color: navyBlue,
                                letterSpacing: 0.5,
                              ),
                            ),
                            pw.TextSpan(
                              text: 'KAVACH',
                              style: pw.TextStyle(
                                fontSize: 20,
                                fontWeight: pw.FontWeight.bold,
                                color: orangeTheme,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Row(
                        mainAxisSize: pw.MainAxisSize.min,
                        children: [
                          pw.Container(width: 30, height: 1.2, color: navyBlue),
                          pw.Padding(
                            padding: const pw.EdgeInsets.symmetric(horizontal: 5),
                            child: pw.Text(
                              'SECURING EVERY EXAM',
                              style: pw.TextStyle(
                                fontSize: 7.5,
                                fontWeight: pw.FontWeight.bold,
                                letterSpacing: 1.4,
                                color: navyBlue,
                              ),
                            ),
                          ),
                          pw.Container(width: 30, height: 1.2, color: orangeTheme),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Right: Unique OMR Sheet Number & APN Number Box
            pw.Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              child: pw.Center(
                child: pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: borderPink, width: 0.8),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(2)),
                  ),
                  child: pw.Column(
                    mainAxisSize: pw.MainAxisSize.min,
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text(
                        'UNIQUE OMR SHEET NUMBER',
                        style: pw.TextStyle(
                          fontSize: 4.8,
                          fontWeight: pw.FontWeight.bold,
                          color: pinkTheme,
                        ),
                      ),
                      pw.SizedBox(height: 1),
                      pw.Text(
                        serialNo.isNotEmpty ? serialNo : '2026-105',
                        style: pw.TextStyle(
                          fontSize: 6.5,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.black,
                          letterSpacing: 0.4,
                        ),
                      ),
                      pw.Container(
                        margin: const pw.EdgeInsets.symmetric(vertical: 1.2),
                        height: 0.5,
                        width: 75,
                        color: borderPink,
                      ),
                      pw.Row(
                        mainAxisSize: pw.MainAxisSize.min,
                        children: [
                          pw.Text(
                            'APM Serial No: ',
                            style: pw.TextStyle(
                              fontSize: 4.8,
                              fontWeight: pw.FontWeight.bold,
                              color: pinkTheme,
                            ),
                          ),
                          pw.Text(
                            apmNumber.isNotEmpty ? apmNumber : '001',
                            style: pw.TextStyle(
                              fontSize: 6,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.black,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),

        pw.SizedBox(height: 3),

        // OMR SHEET Section Title
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          children: [
            pw.Container(width: 35, height: 1, color: pinkTheme),
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 8),
              child: pw.Text(
                'OMR SHEET',
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                  letterSpacing: 1.5,
                  color: PdfColors.black,
                ),
              ),
            ),
            pw.Container(width: 35, height: 1, color: pinkTheme),
          ],
        ),
      ],
    );
  }

  // ── Exam Meta Row (Name, Date, Shift) ──
  static pw.Widget _buildOmrMetaRow(PdfColor pinkTheme) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: pinkTheme, width: 0.8),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text('Name of Exam: ____________________', style: pw.TextStyle(fontSize: 6.5, color: pinkTheme, fontWeight: pw.FontWeight.bold)),
          pw.Text('Date of Exam: ____________________', style: pw.TextStyle(fontSize: 6.5, color: pinkTheme, fontWeight: pw.FontWeight.bold)),
          pw.Text('Shift of Exam: ____________________', style: pw.TextStyle(fontSize: 6.5, color: pinkTheme, fontWeight: pw.FontWeight.bold)),
        ],
      ),
    );
  }

  // ── Candidate Information Grid (Blank for Student fill-in) ──
  static pw.Widget _buildOmrCandidateSection({
    required PdfColor pinkTheme,
    required PdfColor borderPink,
    required String serialNo,
    required String rollNo,
    pw.ImageProvider? omrCodeImage,
  }) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Left Column: Candidate Name (2 rows of boxes), DOB, Signature, QR Code
        pw.Expanded(
          flex: 10,
          child: pw.Container(
            padding: const pw.EdgeInsets.all(3.5),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: borderPink, width: 0.8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(
                  child: pw.Text(
                    'NAME OF CANDIDATE (IN BLOCK LETTERS ONLY)',
                    style: pw.TextStyle(
                      fontSize: 6,
                      fontWeight: pw.FontWeight.bold,
                      color: pinkTheme,
                    ),
                  ),
                ),
                pw.SizedBox(height: 2),
                // 2 Rows of Empty Letter Boxes (18 per row) - For student to fill by hand
                _buildEmptyGridRow(18, 10.5, 10.5, borderPink),
                pw.SizedBox(height: 1.5),
                _buildEmptyGridRow(18, 10.5, 10.5, borderPink),
                pw.SizedBox(height: 3),

                // Left: Date of Birth (Date / Month / Year grouped together)
                // above the Signature box. Right: Unique Code box spanning
                // the full height of both, so the QR can be printed larger.
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      flex: 5,
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                        children: [
                          pw.SizedBox(
                            height: 36,
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                              children: [
                                pw.Container(
                                  padding: const pw.EdgeInsets.symmetric(
                                    vertical: 4,
                                    horizontal: 8,
                                  ),
                                  decoration: pw.BoxDecoration(
                                    color: PdfColor.fromHex('#FF69B4'),
                                    borderRadius: pw.BorderRadius.circular(2),
                                  ),
                                  child: pw.Center(
                                    child: pw.Text(
                                      'DATE OF BIRTH',
                                      style: pw.TextStyle(
                                        fontSize: 6,
                                        fontWeight: pw.FontWeight.bold,
                                        color: PdfColors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                pw.SizedBox(height: 1.5),
                                pw.Row(
                                  mainAxisAlignment: pw.MainAxisAlignment.center,
                                  children: [
                                    pw.Column(
                                      children: [
                                        pw.Text('Date', style: pw.TextStyle(fontSize: 5, color: pinkTheme)),
                                        pw.SizedBox(height: 1),
                                        _buildEmptyGridRow(2, 10.5, 10.5, borderPink),
                                      ],
                                    ),
                                    pw.SizedBox(width: 4),
                                    pw.Column(
                                      children: [
                                        pw.Text('Month', style: pw.TextStyle(fontSize: 5, color: pinkTheme)),
                                        pw.SizedBox(height: 1),
                                        _buildEmptyGridRow(2, 10.5, 10.5, borderPink),
                                      ],
                                    ),
                                    pw.SizedBox(width: 4),
                                    pw.Column(
                                      children: [
                                        pw.Text('Year', style: pw.TextStyle(fontSize: 5, color: pinkTheme)),
                                        pw.SizedBox(height: 1),
                                        _buildEmptyGridRow(4, 10.5, 10.5, borderPink),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          pw.SizedBox(height: 3),
                          // Signature Box
                          pw.Container(
                            height: 72,
                            padding: const pw.EdgeInsets.all(2.5),
                            decoration: pw.BoxDecoration(
                              border: pw.Border.all(color: borderPink, width: 0.8),
                            ),
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                              children: [
                                pw.Text(
                                  'SIGNATURE OF CANDIDATE',
                                  style: pw.TextStyle(
                                    fontSize: 5.5,
                                    fontWeight: pw.FontWeight.bold,
                                    color: pinkTheme,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    pw.SizedBox(width: 3),
                    // Unique Code Box (Security QR Code)
                    pw.Expanded(
                      flex: 5,
                      child: pw.Container(
                        height: 111,
                        padding: const pw.EdgeInsets.all(2),
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(color: borderPink, width: 0.8),
                        ),
                        child: pw.Column(
                          mainAxisAlignment: pw.MainAxisAlignment.center,
                          children: [
                            pw.Text(
                              'UNIQUE CODE',
                              style: pw.TextStyle(
                                fontSize: 5.5,
                                fontWeight: pw.FontWeight.bold,
                                color: pinkTheme,
                              ),
                            ),
                            pw.SizedBox(height: 1),
                            // White margin around the QR (quiet zone) so
                            // scanners can find its edges.
                            pw.Container(
                              color: PdfColors.white,
                              padding: const pw.EdgeInsets.all(4),
                              child: omrCodeImage != null
                                  ? pw.Image(
                                      omrCodeImage,
                                      width: 88,
                                      height: 88,
                                      fit: pw.BoxFit.contain,
                                    )
                                  : pw.BarcodeWidget(
                                      barcode: pw.Barcode.qrCode(),
                                      data: serialNo.isNotEmpty ? serialNo : "PK-EXAM-2026",
                                      width: 88,
                                      height: 88,
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        pw.SizedBox(width: 3),

        // Middle Column: Category & Gender (Empty Circles)
        pw.Expanded(
          flex: 3,
          child: pw.Column(
            children: [
              // Category Box
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: borderPink, width: 0.8),
                ),
                child: pw.Column(
                  children: [
                    pw.Text(
                      'CATEGORY',
                      style: pw.TextStyle(
                        fontSize: 5.5,
                        fontWeight: pw.FontWeight.bold,
                        color: pinkTheme,
                      ),
                    ),
                    pw.SizedBox(height: 1),
                    ...['UR', 'SC', 'ST', 'OBC', 'EWS', 'PwD', 'ESM'].map(
                      (cat) => pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(vertical: 0.6),
                        child: pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              cat,
                              style: pw.TextStyle(
                                fontSize: 5,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.black,
                              ),
                            ),
                            pw.Container(
                              width: 7,
                              height: 7,
                              decoration: pw.BoxDecoration(
                                shape: pw.BoxShape.circle,
                                border: pw.Border.all(color: borderPink, width: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 2),
              // Gender Box
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: borderPink, width: 0.8),
                ),
                child: pw.Column(
                  children: [
                    pw.Text(
                      'GENDER',
                      style: pw.TextStyle(
                        fontSize: 5.5,
                        fontWeight: pw.FontWeight.bold,
                        color: pinkTheme,
                      ),
                    ),
                    pw.SizedBox(height: 1),
                    ...['Male', 'Female'].map(
                      (gen) => pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(vertical: 0.8),
                        child: pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              gen,
                              style: pw.TextStyle(
                                fontSize: 5,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.black,
                              ),
                            ),
                            pw.Container(
                              width: 7,
                              height: 7,
                              decoration: pw.BoxDecoration(
                                shape: pw.BoxShape.circle,
                                border: pw.Border.all(color: borderPink, width: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        pw.SizedBox(width: 3),

        // Right Column: Hall Number, Seat Number & Unique OMR Sheet Number
        pw.Expanded(
          flex: 6,
          child: pw.Column(
            children: [
              pw.Row(
                children: [
                  // Hall Number Matrix
                  pw.Expanded(
                    child: _buildDigitMatrixBox(
                      title: 'HALL NUMBER',
                      digitsCount: 3,
                      pinkTheme: pinkTheme,
                      borderPink: borderPink,
                    ),
                  ),
                  pw.SizedBox(width: 2.5),
                  // Seat Number Matrix
                  pw.Expanded(
                    child: _buildDigitMatrixBox(
                      title: 'SEAT NUMBER',
                      digitsCount: 3,
                      pinkTheme: pinkTheme,
                      borderPink: borderPink,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 2),
              // Candidate Roll Number Box
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 2.5),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: borderPink, width: 0.8),
                ),
                child: pw.Column(
                  children: [
                    pw.Text(
                      'ROLL NUMBER',
                      style: pw.TextStyle(
                        fontSize: 5.5,
                        fontWeight: pw.FontWeight.bold,
                        color: pinkTheme,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.center,
                      children: List.generate(
                        10,
                        (i) => pw.Container(
                          width: 11.5,
                          height: 11.5,
                          margin: const pw.EdgeInsets.symmetric(horizontal: 1.2),
                          decoration: pw.BoxDecoration(
                            border: pw.Border.all(color: borderPink, width: 0.7),
                          ),
                          child: pw.Center(
                            child: pw.Text(
                              i < rollNo.length ? rollNo[i] : '',
                              style: pw.TextStyle(
                                fontSize: 7,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.black,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Digit Matrix Box (Hall & Seat Number) ──
  static pw.Widget _buildDigitMatrixBox({
    required String title,
    required int digitsCount,
    required PdfColor pinkTheme,
    required PdfColor borderPink,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 2.5, vertical: 2),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: borderPink, width: 0.8),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 5,
              fontWeight: pw.FontWeight.bold,
              color: pinkTheme,
            ),
          ),
          pw.SizedBox(height: 1.5),
          // Top Input digit boxes (empty)
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
            children: List.generate(
              digitsCount,
              (_) => pw.Container(
                width: 9,
                height: 9,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: borderPink, width: 0.7),
                ),
              ),
            ),
          ),
          pw.SizedBox(height: 1.5),
          // Matrix 0 to 9 (Empty / unshaded bubbles)
          ...List.generate(10, (digit) {
            return pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 0.3),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: List.generate(
                  digitsCount,
                  (_) => pw.Container(
                    width: 7,
                    height: 7,
                    decoration: pw.BoxDecoration(
                      shape: pw.BoxShape.circle,
                      border: pw.Border.all(color: borderPink, width: 0.6),
                    ),
                    child: pw.Center(
                      child: pw.Text(
                        '$digit',
                        style: pw.TextStyle(
                          fontSize: 4,
                          fontWeight: pw.FontWeight.bold,
                          color: borderPink,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // ── 100 Questions OMR Matrix & Instructions ──
  static pw.Widget _buildOmrQuestionsAndInstructions({
    required PdfColor pinkTheme,
    required PdfColor borderPink,
  }) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        // Column 1: Q 1 to 25
        _buildQuestionsColumn(1, 25, pinkTheme, borderPink),
        pw.SizedBox(width: 3),
        // Column 2: Q 26 to 50
        _buildQuestionsColumn(26, 50, pinkTheme, borderPink),
        pw.SizedBox(width: 3),
        // Column 3: Q 51 to 75
        _buildQuestionsColumn(51, 75, pinkTheme, borderPink),
        pw.SizedBox(width: 3),
        // Column 4: Q 76 to 100
        _buildQuestionsColumn(76, 100, pinkTheme, borderPink),
        pw.SizedBox(width: 8),

        pw.Expanded(
          flex: 6,
          child: _buildOmrInstructionsBox(pinkTheme, borderPink),
        ),
      ],
    );
  }

  // ── Questions Column (25 Questions with A, B, C, D empty bubbles) ──
  static pw.Widget _buildQuestionsColumn(
    int startQ,
    int endQ,
    PdfColor pinkTheme,
    PdfColor borderPink,
  ) {
    return pw.Expanded(
      flex: 5,
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: borderPink, width: 0.8),
        ),
        child: pw.Column(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            // Header Row
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Q.No.', style: pw.TextStyle(fontSize: 4.8, fontWeight: pw.FontWeight.bold, color: pinkTheme)),
                pw.Text('A', style: pw.TextStyle(fontSize: 4.8, fontWeight: pw.FontWeight.bold, color: pinkTheme)),
                pw.Text('B', style: pw.TextStyle(fontSize: 4.8, fontWeight: pw.FontWeight.bold, color: pinkTheme)),
                pw.Text('C', style: pw.TextStyle(fontSize: 4.8, fontWeight: pw.FontWeight.bold, color: pinkTheme)),
                pw.Text('D', style: pw.TextStyle(fontSize: 4.8, fontWeight: pw.FontWeight.bold, color: pinkTheme)),
              ],
            ),
            pw.Divider(color: borderPink, thickness: 0.5, height: 1.5),
            // 25 Rows
            ...List.generate(endQ - startQ + 1, (i) {
              final qNo = startQ + i;
              return pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 0.3),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.SizedBox(
                      width: 9,
                      child: pw.Text(
                        '$qNo',
                        style: pw.TextStyle(
                          fontSize:8,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.black,
                        ),
                      ),
                    ),
                    ...['A', 'B', 'C', 'D'].map(
                      (opt) => pw.Container(
                        width: 6.8,
                        height: 6.8,
                        decoration: pw.BoxDecoration(
                          shape: pw.BoxShape.circle,
                          border: pw.Border.all(color: borderPink, width: 0.55),
                        ),
                        child: pw.Center(
                          child: pw.Text(
                            opt,
                            style: pw.TextStyle(
                              fontSize: 3.8,
                              fontWeight: pw.FontWeight.bold,
                              color: borderPink,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  // ── Instructions Box (Rules, Correct Method & Wrong Methods) ──
  static pw.Widget _buildOmrInstructionsBox(
    PdfColor pinkTheme,
    PdfColor borderPink,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(3),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: borderPink, width: 0.8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Center(
            child: pw.Text(
              'INSTRUCTIONS FOR\nMARKING OMR SHEET',
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                fontSize: 5,
                fontWeight: pw.FontWeight.bold,
                color: pinkTheme,
              ),
            ),
          ),
          pw.SizedBox(height: 1.5),
          pw.Text(
            '1. Use Black/Blue ball point\n   pen for writing.',
            style: const pw.TextStyle(fontSize: 8),
          ),
          pw.Text(
            '2. Darken only one circle for\n   marking response against\n   the question to answer.',
            style: const pw.TextStyle(fontSize: 8),
          ),
          pw.Text(
            '3. To record response, darken\n   completely the circle.',
            style: const pw.TextStyle(fontSize: 8),
          ),
          pw.Divider(color: borderPink, thickness: 0.5, height: 2),
          pw.Center(
            child: pw.Text(
              'CORRECT METHOD',
              style: pw.TextStyle(
                fontSize: 4.8,
                fontWeight: pw.FontWeight.bold,
                color: pinkTheme,
              ),
            ),
          ),
          pw.SizedBox(height: 1),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              pw.Container(
                width: 7.5,
                height: 7.5,
                decoration: pw.BoxDecoration(
                  shape: pw.BoxShape.circle,
                  border: pw.Border.all(color: borderPink, width: 0.6),
                ),
              ),
              pw.SizedBox(width: 2.5),
              pw.Container(
                width: 7.5,
                height: 7.5,
                decoration: const pw.BoxDecoration(
                  shape: pw.BoxShape.circle,
                  color: PdfColors.black,
                ),
              ),
              pw.SizedBox(width: 2.5),
              pw.Container(
                width: 7.5,
                height: 7.5,
                decoration: pw.BoxDecoration(
                  shape: pw.BoxShape.circle,
                  border: pw.Border.all(color: borderPink, width: 0.6),
                ),
              ),
            ],
          ),
          pw.Divider(color: borderPink, thickness: 0.5, height: 2),
          pw.Center(
            child: pw.Text(
              'WRONG METHODS',
              style: pw.TextStyle(
                fontSize: 4.8,
                fontWeight: pw.FontWeight.bold,
                color: pinkTheme,
              ),
            ),
          ),
          pw.SizedBox(height: 1),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              _buildWrongBubble('X', borderPink),
              pw.SizedBox(width: 2.5),
              _buildWrongBubble('X', borderPink),
              pw.SizedBox(width: 2.5),
              pw.Container(
                width: 7.5,
                height: 7.5,
                decoration: pw.BoxDecoration(
                  shape: pw.BoxShape.circle,
                  border: pw.Border.all(color: borderPink, width: 0.6),
                ),
              ),
            ],
          ),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              pw.Container(
                width: 6.5,
                height: 6.5,
                decoration: pw.BoxDecoration(
                  shape: pw.BoxShape.circle,
                  border: pw.Border.all(color: borderPink, width: 0.6),
                ),
              ),
              pw.SizedBox(width: 2.5),
              _buildWrongBubble('/', borderPink),
              pw.SizedBox(width: 2.5),
              pw.Container(
                width: 6.5,
                height: 6.5,
                decoration: pw.BoxDecoration(
                  shape: pw.BoxShape.circle,
                  border: pw.Border.all(color: borderPink, width: 0.6),
                ),
              ),
            ],
          ),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              _buildWrongBubble('/', borderPink),
              pw.SizedBox(width: 2.5),
              _buildWrongBubble('X', borderPink),
              pw.SizedBox(width: 2.5),
              pw.Container(
                width: 6.5,
                height: 6.5,
                decoration: pw.BoxDecoration(
                  shape: pw.BoxShape.circle,
                  border: pw.Border.all(color: borderPink, width: 0.6),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildWrongBubble(String symbol, PdfColor borderPink) {
    return pw.Container(
      width: 7.5,
      height: 7.5,
      decoration: pw.BoxDecoration(
        shape: pw.BoxShape.circle,
        border: pw.Border.all(color: borderPink, width: 0.6),
      ),
      child: pw.Center(
        child: pw.Text(
          symbol,
          style: pw.TextStyle(
            fontSize: 4,
            color: borderPink,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ),
    );
  }

  static pw.Widget _buildEmptyGridRow(int count, double width, double height, PdfColor borderPink) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.center,
      children: List.generate(
        count,
        (_) => pw.Container(
          width: width,
          height: height,
          margin: const pw.EdgeInsets.symmetric(horizontal: 0.4),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: borderPink, width: 0.6),
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // 4 DEDICATED ROUGH WORK SHEETS
  // ─────────────────────────────────────────────────────────────
  static pw.Widget _buildRoughSheet({
    required int sheetNumber,
    required int totalSheets,
    required dynamic candidate,
    required String serialNo,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey600, width: 1.5),
      ),
      child: pw.Stack(
        children: [
          // Background Watermark
          pw.Center(
            child: pw.Transform.rotate(
              angle: -0.5,
              child: pw.Text(
                'SPACE FOR ROUGH WORK\n(DO NOT DETACH)',
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: 32,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.grey300,
                ),
              ),
            ),
          ),
          // Content
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // Header
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                color: PdfColors.grey200,
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'ROUGH WORK SHEET ($sheetNumber of $totalSheets)',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blueGrey900,
                      ),
                    ),
                    pw.Text(
                      'CANDIDATE SL NO: ${serialNo.replaceFirst('OMR', 'RWS')}',

                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.red900,
                      ),
                    ),
                    pw.Text(
                      'Roll: ${candidate.rollNo}',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                'Candidates may use this sheet for calculations, rough notes, and draft workings. This sheet must remain attached with the booklet.',
                style: const pw.TextStyle(
                  fontSize: 7.5,
                  color: PdfColors.grey700,
                ),
              ),
              pw.Divider(color: PdfColors.grey400),
              pw.Spacer(),
              pw.Divider(color: PdfColors.grey400),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Candidate: ${candidate.name}',
                    style: const pw.TextStyle(fontSize: 7.5),
                  ),
                  pw.Text(
                    'Sheet $sheetNumber of $totalSheets | Security Code: $serialNo',
                    style: const pw.TextStyle(
                      fontSize: 7.5,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
