import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class SubmissionRecord {
  final String submissionId;
  final String candidateName;
  final String rollNo;
  final String dob;
  final String examName;
  final String centerName;
  final String hallNo;
  final String questionPaperNo;
  final String localPdfPath;
  final int fileSizeBytes;
  final String submittedAt;
  final String status;

  SubmissionRecord({
    required this.submissionId,
    required this.candidateName,
    required this.rollNo,
    required this.dob,
    required this.examName,
    required this.centerName,
    required this.hallNo,
    required this.questionPaperNo,
    required this.localPdfPath,
    required this.fileSizeBytes,
    required this.submittedAt,
    this.status = "SUBMITTED",
  });

  Map<String, dynamic> toJson() => {
        'submissionId': submissionId,
        'candidateName': candidateName,
        'rollNo': rollNo,
        'dob': dob,
        'examName': examName,
        'centerName': centerName,
        'hallNo': hallNo,
        'questionPaperNo': questionPaperNo,
        'localPdfPath': localPdfPath,
        'fileSizeBytes': fileSizeBytes,
        'submittedAt': submittedAt,
        'status': status,
      };

  factory SubmissionRecord.fromJson(Map<String, dynamic> json) =>
      SubmissionRecord(
        submissionId: json['submissionId']?.toString() ?? '',
        candidateName: json['candidateName']?.toString() ?? '',
        rollNo: json['rollNo']?.toString() ?? '',
        dob: json['dob']?.toString() ?? '',
        examName: json['examName']?.toString() ?? '',
        centerName: json['centerName']?.toString() ?? '',
        hallNo: json['hallNo']?.toString() ?? '',
        questionPaperNo: json['questionPaperNo']?.toString() ?? '',
        localPdfPath: json['localPdfPath']?.toString() ?? '',
        fileSizeBytes: (json['fileSizeBytes'] as num?)?.toInt() ?? 0,
        submittedAt: json['submittedAt']?.toString() ?? '',
        status: json['status']?.toString() ?? 'SUBMITTED',
      );
}

class SubmissionStorageService {
  static const String _folderName = "exam_submissions";
  static const String _masterIndexFileName = "submissions_master_log.json";

  /// Gets or creates the dedicated directory:
  /// 1. Prioritizes public Download directory: /storage/emulated/0/Download/exam_submissions/
  ///    (Directly visible in phone's "My Files" / "Files by Google" app!)
  /// 2. Falls back to app external files: /storage/emulated/0/Android/data/.../files/exam_submissions/
  /// 3. Falls back to app documents directory
  static Future<Directory> _getSubmissionsDirectory() async {
    // 1. Try public Download folder (directly visible in phone's Files/Downloads!)
    try {
      final publicDownload =
          Directory("/storage/emulated/0/Download/$_folderName");
      if (!await publicDownload.exists()) {
        await publicDownload.create(recursive: true);
      }
      debugPrint(
          "📁 [SubmissionStorageService] Using Public Download Folder: ${publicDownload.path}");
      return publicDownload;
    } catch (e) {
      debugPrint("⚠️ Could not write to /storage/emulated/0/Download: $e");
    }

    // 2. Try App's External Storage (Visible in Android/data/... folder)
    try {
      final extDir = await getExternalStorageDirectory();
      if (extDir != null) {
        final extSubmissions = Directory("${extDir.path}/$_folderName");
        if (!await extSubmissions.exists()) {
          await extSubmissions.create(recursive: true);
        }
        debugPrint(
            "📁 [SubmissionStorageService] Using External Files Folder: ${extSubmissions.path}");
        return extSubmissions;
      }
    } catch (e) {
      debugPrint("⚠️ Could not write to getExternalStorageDirectory: $e");
    }

    // 3. Fallback to app documents directory
    final docsDir = await getApplicationDocumentsDirectory();
    final submissionsDir = Directory("${docsDir.path}/$_folderName");
    if (!await submissionsDir.exists()) {
      await submissionsDir.create(recursive: true);
    }
    debugPrint(
        "📁 [SubmissionStorageService] Using App Documents Folder: ${submissionsDir.path}");
    return submissionsDir;
  }

  /// Proactively ensures the folder exists on device so it is visible immediately
  static Future<String> initStorageDirectory() async {
    final dir = await _getSubmissionsDirectory();
    return dir.path;
  }

  /// Saves a complete candidate exam submission into device internal storage:
  /// 1. Copies the scanned PDF sheet into `<docsDir>/exam_submissions/`
  /// 2. Saves candidate metadata JSON: `<submissionId>_meta.json`
  /// 3. Appends record to `submissions_master_log.json`
  static Future<SubmissionRecord?> saveSubmission({
    required String candidateName,
    required String rollNo,
    required String submissionId,
    required String dob,
    required String examName,
    required String centerName,
    required String hallNo,
    required String questionPaperNo,
    required PlatformFile? scannedFile,
  }) async {
    try {
      final dir = await _getSubmissionsDirectory();
      final now = DateTime.now().toIso8601String();

      String savedPdfPath = "";
      int fileSize = 0;

      // Clean candidate name and roll number for safe filesystem naming
      final cleanName = candidateName
          .trim()
          .replaceAll(RegExp(r'[^\w\s\-]'), '')
          .replaceAll(RegExp(r'\s+'), '_');
      final cleanRoll = rollNo.trim().replaceAll(RegExp(r'[^\w\-]'), '');
      final baseFileName = (cleanName.isNotEmpty && cleanRoll.isNotEmpty)
          ? "${cleanName}_$cleanRoll"
          : (cleanRoll.isNotEmpty
              ? cleanRoll
              : (cleanName.isNotEmpty ? cleanName : (submissionId.isNotEmpty ? submissionId : "Scanned_OMR")));

      // 1. Copy scanned file into internal storage
      if (scannedFile?.path != null && scannedFile!.path!.isNotEmpty) {
        final originalFile = File(scannedFile.path!);
        if (await originalFile.exists()) {
          final destPath = "${dir.path}/$baseFileName.pdf";
          final copiedFile = await originalFile.copy(destPath);
          savedPdfPath = copiedFile.path;
          fileSize = await copiedFile.length();
        }
      }

      final record = SubmissionRecord(
        submissionId: submissionId,
        candidateName: candidateName,
        rollNo: rollNo,
        dob: dob,
        examName: examName,
        centerName: centerName,
        hallNo: hallNo,
        questionPaperNo: questionPaperNo,
        localPdfPath: savedPdfPath,
        fileSizeBytes: fileSize,
        submittedAt: now,
      );

      // 2. Save individual candidate metadata JSON
      final metaFile = File("${dir.path}/${baseFileName}_meta.json");
      await metaFile.writeAsString(
        const JsonEncoder.withIndent('  ').convert(record.toJson()),
      );

      // 3. Append to master index log
      await _appendToMasterLog(dir, record);

      debugPrint("💾 [SubmissionStorageService] Successfully saved submission locally!");
      debugPrint("   📄 Saved PDF: $savedPdfPath");
      debugPrint("   📝 Metadata: ${metaFile.path}");

      return record;
    } catch (e) {
      debugPrint("❌ [SubmissionStorageService] Error saving submission locally: $e");
      return null;
    }
  }

  /// Appends record to the master index file
  static Future<void> _appendToMasterLog(
    Directory dir,
    SubmissionRecord record,
  ) async {
    try {
      final masterFile = File("${dir.path}/$_masterIndexFileName");
      List<dynamic> list = [];

      if (await masterFile.exists()) {
        final content = await masterFile.readAsString();
        if (content.trim().isNotEmpty) {
          final decoded = jsonDecode(content);
          if (decoded is List) {
            list = decoded;
          }
        }
      }

      // Check if duplicate submissionId exists; if so, replace it
      final existingIndex = list.indexWhere(
        (item) => item is Map && item['submissionId'] == record.submissionId,
      );

      if (existingIndex >= 0) {
        list[existingIndex] = record.toJson();
      } else {
        list.add(record.toJson());
      }

      await masterFile.writeAsString(
        const JsonEncoder.withIndent('  ').convert(list),
      );
    } catch (e) {
      debugPrint("⚠️ [SubmissionStorageService] Error updating master log: $e");
    }
  }

  /// Retrieves all saved submission records from the device
  static Future<List<SubmissionRecord>> getAllSavedSubmissions() async {
    try {
      final dir = await _getSubmissionsDirectory();
      final masterFile = File("${dir.path}/$_masterIndexFileName");
      if (!await masterFile.exists()) return [];

      final content = await masterFile.readAsString();
      if (content.trim().isEmpty) return [];

      final decoded = jsonDecode(content);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map((json) => SubmissionRecord.fromJson(json))
            .toList();
      }
      return [];
    } catch (e) {
      debugPrint("⚠️ [SubmissionStorageService] Error reading submissions: $e");
      return [];
    }
  }

  /// Returns storage path for viewing/debugging
  static Future<String> getSubmissionsStoragePath() async {
    final dir = await _getSubmissionsDirectory();
    return dir.path;
  }
}
