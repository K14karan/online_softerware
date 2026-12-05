import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ReceiptPrintResult {
  final bool isSuccess;
  final String message;
  final String? printerName;

  ReceiptPrintResult({
    required this.isSuccess,
    required this.message,
    this.printerName,
  });
}

class ReceiptPrinterService {
  static Future<ReceiptPrintResult> printExamReceipt({
    String candidateName = "Candidate",
    String rollNo = "",
    String dob = "",
    String examName = "EXAMINATION 2026",
    String agencyName = "NATIONAL TESTING AGENCY",
    String centerName = "Examination Centre",
    String copyType = "INVIGILATORS COPY",
    String? questionPaperNo,
    String submissionId = "",
    String status = "SUCCESS",
    DateTime? dateTime,
    String apmSerialNo = "001",
  }) async {
    try {
      final pdf = pw.Document();
      final now = dateTime ?? DateTime.now();

      final dateStr =
          "${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}";
      final timeStr =
          "${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}";

      pw.MemoryImage? logoImage;
      try {
        final logoBytes =
            await rootBundle.load('assets/pariksha_kavach_logo.png');
        logoImage = pw.MemoryImage(logoBytes.buffer.asUint8List());
      } catch (e) {
        debugPrint("Could not load receipt logo asset: $e");
      }

      final effectiveAgencyName = agencyName.isNotEmpty &&
              agencyName != "NATIONAL TESTING AGENCY"
          ? agencyName
          : "BHARTIYA PARIKSHA BOARD";
      final effectiveCenterName =
          centerName.isNotEmpty && centerName != "Examination Centre"
              ? centerName
              : "BPP Zone Noida";
      // APM Serial No for thermal receipt — normalized to '001'
      final finalApmSerialNo = _normalizeApmSerialNo(apmSerialNo);

      // Standard POS thermal paper roll format (ample height to prevent auto-scaling)
      const pageFormat = PdfPageFormat(
        80 * PdfPageFormat.mm,
        240 * PdfPageFormat.mm,
        marginLeft: 2 * PdfPageFormat.mm,
        marginRight: 2 * PdfPageFormat.mm,
        marginTop: 2 * PdfPageFormat.mm,
        marginBottom: 2 * PdfPageFormat.mm,
      );

      // ── 1. INVIGILATORS COPY ──
      pdf.addPage(
        pw.Page(
          pageFormat: pageFormat,
          build: (pw.Context context) => _buildReceiptWidget(
            copyType: "INVIGILATORS COPY",
            logoImage: logoImage,
            agencyName: effectiveAgencyName,
            centerName: effectiveCenterName,
            dateStr: dateStr,
            timeStr: timeStr,
            rollNo: rollNo,
            candidateName: candidateName,
            dob: dob,
            apmSerialNo: finalApmSerialNo,
          ),
        ),
      );

      // ── 2. STUDENT'S COPY ──
      pdf.addPage(
        pw.Page(
          pageFormat: pageFormat,
          build: (pw.Context context) => _buildReceiptWidget(
            copyType: "STUDENT'S COPY",
            logoImage: logoImage,
            agencyName: effectiveAgencyName,
            centerName: effectiveCenterName,
            dateStr: dateStr,
            timeStr: timeStr,
            rollNo: rollNo,
            candidateName: candidateName,
            dob: dob,
            apmSerialNo: finalApmSerialNo,
          ),
        ),
      );

      // Safely check for thermal printers
      Printer? targetPrinter;
      try {
        final printers = await Printing.listPrinters();
        if (printers.isNotEmpty) {
          targetPrinter = printers.firstWhere(
            (p) =>
                p.name.toLowerCase().contains("dcode") ||
                p.name.toLowerCase().contains("rp30") ||
                p.name.toLowerCase().contains("pos") ||
                p.name.toLowerCase().contains("thermal") ||
                p.name.toLowerCase().contains("receipt"),
            orElse: () => printers.first,
          );
        }
      } catch (e) {
        debugPrint("listPrinters not supported: $e");
      }

      if (targetPrinter != null) {
        try {
          final bool isSuccess = await Printing.directPrintPdf(
            printer: targetPrinter,
            onLayout: (PdfPageFormat format) async => pdf.save(),
          );

          if (isSuccess) {
            return ReceiptPrintResult(
              isSuccess: true,
              message: "Receipt printed to ${targetPrinter.name}",
              printerName: targetPrinter.name,
            );
          }
        } catch (e) {
          debugPrint("directPrintPdf error: $e");
        }
      }

      // Android Print Spooler Fallback
      final bool printed = await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf.save(),
        name: "Exam_Receipt_$submissionId",
        usePrinterSettings: true,
      );

      if (printed) {
        return ReceiptPrintResult(
          isSuccess: true,
          message: "Receipt sent to Print Manager",
        );
      } else {
        return ReceiptPrintResult(
          isSuccess: false,
          message: "Print action cancelled or busy",
        );
      }
    } catch (e) {
      debugPrint("Thermal Receipt Print Exception: $e");
      return ReceiptPrintResult(
        isSuccess: false,
        message: "Print Error: ${e.toString()}",
      );
    }
  }

  static pw.Widget _buildReceiptWidget({
    required String copyType,
    required pw.MemoryImage? logoImage,
    required String agencyName,
    required String centerName,
    required String dateStr,
    required String timeStr,
    required String rollNo,
    required String candidateName,
    required String dob,
    required String apmSerialNo,
  }) {
    return pw.Center(
      child: pw.Container(
        width: double.infinity,
        alignment: pw.Alignment.center,
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          mainAxisAlignment: pw.MainAxisAlignment.start,
          children: [
            // ── Pariksha Kavach Logo (Centered) ──
            if (logoImage != null) ...[
              pw.Center(
                child: pw.Container(
                  height: 55,
                  child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                ),
              ),
              pw.SizedBox(height: 5),
            ],

          // ── Agency / Board Name ──
          pw.Center(
            child: pw.Text(
              agencyName,
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
              ),
              textAlign: pw.TextAlign.center,
            ),
          ),
          pw.SizedBox(height: 3),

          // ── Center Name & Address ──
          pw.Center(
            child: pw.Text(
              centerName,
              style: const pw.TextStyle(
                fontSize: 9,
              ),
              textAlign: pw.TextAlign.center,
            ),
          ),
          pw.SizedBox(height: 6),

          // ── Copy Type Box (e.g. INVIGILATORS COPY or STUDENT'S COPY) ──
          pw.Center(
            child: pw.Container(
              padding:
                  const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.black, width: 1),
              ),
              child: pw.Text(
                copyType,
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                ),
                textAlign: pw.TextAlign.center,
              ),
            ),
          ),
          pw.SizedBox(height: 4),

          // ── Divider ──
          pw.Center(
            child: pw.Text(
              "****************************************",
              style: pw.TextStyle(
                  fontSize: 8, fontWeight: pw.FontWeight.bold),
            ),
          ),

          // ── Date & Time Row ──
          pw.Center(
            child: pw.Container(
              width: 200,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    dateStr,
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    timeStr,
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Divider ──
          pw.Center(
            child: pw.Text(
              "****************************************",
              style: pw.TextStyle(
                  fontSize: 8, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 4),

          // ── Candidate Info Rows (Centered Block) ──
          _buildKeyValueRow("ROLL NO", rollNo),
          pw.SizedBox(height: 3),
          _buildKeyValueRow("NAME", candidateName),
          pw.SizedBox(height: 3),
          _buildKeyValueRow("DOB", dob),
          pw.SizedBox(height: 4),

          // ── Divider ──
          pw.Center(
            child: pw.Text(
              "****************************************",
              style: pw.TextStyle(
                  fontSize: 8, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 4),

          // ── APM Serial No (Centered Block) ──
          _buildKeyValueRow("APM SERIAL NO", apmSerialNo),
          pw.SizedBox(height: 4),

          // ── Divider ──
          pw.Center(
            child: pw.Text(
              "****************************************",
              style: pw.TextStyle(
                  fontSize: 8, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 6),

          // ── Signature Box (Centered) ──
          pw.Center(
            child: pw.Text(
              "SIGNATURE",
              style: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.SizedBox(height: 3),
          pw.Center(
            child: pw.Container(
              height: 35,
              width: 200,
              decoration: pw.BoxDecoration(
                border: pw.Border.all(
                  color: PdfColors.black,
                  width: 1,
                  style: pw.BorderStyle.dashed,
                ),
              ),
            ),
          ),
          pw.SizedBox(height: 6),

          // ── Footer ──
          pw.Center(
            child: pw.Text(
              "EXAMINATION COMPLETED SUCCESSFULLY",
              style: pw.TextStyle(
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
              ),
              textAlign: pw.TextAlign.center,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Center(
            child: pw.Text(
              "Thank You!  BEST OF LUCK",
              style: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
              ),
              textAlign: pw.TextAlign.center,
            ),
          ),
        ],
      ),
    ),
  );
  }

  static pw.Widget _buildKeyValueRow(String key, String value) {
    return pw.Center(
      child: pw.Container(
        width: 200,
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.start,
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              width: 90,
              child: pw.Text(
                "$key :",
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.Expanded(
              child: pw.Text(
                value,
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Normalizes APM Serial Number to standard 3-digit format (e.g. 001).
  /// Replaces old test/room values like '010' or '0010' with '001',
  /// and strips prefixes like 'APMN' or 'APM'.
  static String _normalizeApmSerialNo(String input) {
    var val = input.trim();
    if (val.isEmpty || val == "010" || val == "0010") {
      return "001";
    }
    final upper = val.toUpperCase();
    if (upper.startsWith("APMN")) {
      val = val.substring(4).trim();
    } else if (upper.startsWith("APM")) {
      val = val.substring(3).trim();
    }
    if (val.isEmpty || val == "010" || val == "0010") {
      return "001";
    }
    final numVal = int.tryParse(val);
    if (numVal != null) {
      if (numVal == 10) return "001";
      return numVal.toString().padLeft(3, '0');
    }
    return val;
  }
}
