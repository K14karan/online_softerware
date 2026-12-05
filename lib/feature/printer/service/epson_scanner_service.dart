import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class EpsonScannerService {
  static const MethodChannel _channel =
      MethodChannel('com.online_exam/epson_launcher');

  /// Checks if an Epson Scanner is physically connected via USB OTG.
  static Future<bool> isUsbScannerConnected() async {
    try {
      final bool connected =
          await _channel.invokeMethod('isUsbScannerConnected');
      debugPrint('🔌 [EpsonScannerService] isUsbScannerConnected: $connected');
      return connected;
    } on PlatformException catch (e) {
      debugPrint('⚠️ [EpsonScannerService] PlatformException in isUsbScannerConnected: $e');
      return false;
    } catch (e) {
      debugPrint('⚠️ [EpsonScannerService] Exception in isUsbScannerConnected: $e');
      return false;
    }
  }

  /// Retrieves connected USB scanner information (productName, devicePath, etc.)
  static Future<Map<String, dynamic>> getUsbScannerInfo() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('getUsbScannerInfo');
      return res ?? {'connected': false};
    } catch (e) {
      debugPrint('⚠️ [EpsonScannerService] Error getting USB scanner info: $e');
      return {'connected': false, 'error': e.toString()};
    }
  }

  /// Directly scans paper sheet via USB OTG using the Epson Scan SDK.
  /// Automatically packages the scanned page into a PDF and returns the [PlatformFile].
  static Future<PlatformFile?> scanViaUsb({
    int dpi = 200,
    bool isColor = true,
    String? candidateName,
    String? rollNo,
  }) async {
    try {
      debugPrint('🚀 [EpsonScannerService] Triggering native scanViaUsb (dpi: $dpi, isColor: $isColor, candidate: $candidateName, roll: $rollNo)...');
      final String? pdfPath = await _channel.invokeMethod<String>(
        'scanViaUsb',
        {
          'dpi': dpi,
          'isColor': isColor,
          'candidateName': candidateName,
          'rollNo': rollNo,
        },
      );

      if (pdfPath != null && pdfPath.isNotEmpty) {
        final file = File(pdfPath);
        if (await file.exists()) {
          final fileName = file.path.split(Platform.pathSeparator).last;
          final fileSize = await file.length();
          debugPrint('✅ [EpsonScannerService] Scan successful! PDF: ${file.path} ($fileSize bytes)');
          return PlatformFile(
            name: fileName,
            path: file.path,
            size: fileSize,
          );
        }
      }
      return null;
    } on PlatformException catch (e) {
      debugPrint('❌ [EpsonScannerService] PlatformException in scanViaUsb: ${e.message}');
      rethrow;
    } catch (e) {
      debugPrint('❌ [EpsonScannerService] Exception in scanViaUsb: $e');
      rethrow;
    }
  }

  /// Opens the system File Picker to select the scanned exam paper PDF/image manually (fallback)
  static Future<PlatformFile?> pickScannedDocument() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        debugPrint('📂 [EpsonScannerService] Manual file picked: ${result.files.first.name}');
        return result.files.first;
      }
      return null;
    } catch (e) {
      debugPrint('⚠️ [EpsonScannerService] Error picking file: $e');
      return null;
    }
  }
}
