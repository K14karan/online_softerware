import 'package:flutter/services.dart';

class RdServiceResult {
  final bool isSuccess;
  final String errCode;
  final String errInfo;
  final String rawXml;
  final String? errorMessage;

  RdServiceResult({
    required this.isSuccess,
    required this.errCode,
    required this.errInfo,
    required this.rawXml,
    this.errorMessage,
  });
}

class RdServiceHelper {
  static const MethodChannel _channel = MethodChannel('com.online_exam/rd_service');

  /// Generates the standard UIDAI / Mantra PidOptions XML
  /// [format] : "0" for ISO 19794-2 template, "1" for ANSI 378 template
  /// [timeout] : timeout in milliseconds (default 10000ms)
  static String buildPidOptions({
    String format = '0',
    int timeout = 10000,
    String env = 'P',
  }) {
    return '<PidOptions ver="2.0">'
        '<Opts env="$env" fCount="1" fType="2" format="$format" '
        'iCount="0" iType="0" pCount="0" pType="0" pidVer="2.0" '
        'posh="UNKNOWN" timeout="$timeout"/>'
        '</PidOptions>';
  }

  /// Generates the standard UIDAI / Mantra PidOptions XML for Iris
  /// [format] : "0" for ISO template
  /// [timeout] : timeout in milliseconds (default 10000ms)
  static String buildIrisPidOptions({
    String format = '0',
    int timeout = 10000,
    String env = 'P',
  }) {
    return '<PidOptions ver="2.0">'
        '<Opts env="$env" fCount="0" fType="0" format="$format" '
        'iCount="1" iType="0" pCount="0" pType="0" pidVer="2.0" '
        'posh="UNKNOWN" timeout="$timeout"/>'
        '</PidOptions>';
  }

  /// Triggers the Mantra MIS100V2 Iris RD Service capture Intent
  static Future<RdServiceResult> captureIris({
    String format = '0',
    int timeout = 10000,
  }) async {
    final pidOptions = buildIrisPidOptions(format: format, timeout: timeout);

    try {
      final String? responseXml = await _channel.invokeMethod<String>(
        'captureIris',
        {'pidOptions': pidOptions},
      );

      if (responseXml == null || responseXml.isEmpty) {
        return RdServiceResult(
          isSuccess: false,
          errCode: '-1',
          errInfo: 'Empty response received from Iris RD Service.',
          rawXml: '',
        );
      }

      return parsePidData(responseXml);
    } on PlatformException catch (e) {
      return RdServiceResult(
        isSuccess: false,
        errCode: e.code,
        errInfo: e.message ?? 'Platform exception occurred',
        rawXml: '',
        errorMessage: e.message,
      );
    } catch (e) {
      return RdServiceResult(
        isSuccess: false,
        errCode: 'UNKNOWN_ERROR',
        errInfo: e.toString(),
        rawXml: '',
        errorMessage: e.toString(),
      );
    }
  }

  /// Triggers the Mantra RD Service capture Intent
  static Future<RdServiceResult> captureFingerprint({
    String format = '0',
    int timeout = 10000,
  }) async {
    final pidOptions = buildPidOptions(format: format, timeout: timeout);

    try {
      final String? responseXml = await _channel.invokeMethod<String>(
        'captureFingerprint',
        {'pidOptions': pidOptions},
      );

      if (responseXml == null || responseXml.isEmpty) {
        return RdServiceResult(
          isSuccess: false,
          errCode: '-1',
          errInfo: 'Empty response received from RD Service.',
          rawXml: '',
        );
      }

      return parsePidData(responseXml);
    } on PlatformException catch (e) {
      return RdServiceResult(
        isSuccess: false,
        errCode: e.code,
        errInfo: e.message ?? 'Platform exception occurred',
        rawXml: '',
        errorMessage: e.message,
      );
    } catch (e) {
      return RdServiceResult(
        isSuccess: false,
        errCode: 'UNKNOWN_ERROR',
        errInfo: e.toString(),
        rawXml: '',
        errorMessage: e.toString(),
      );
    }
  }

  /// Helper parser to extract errCode and errInfo from PidData XML response
  static RdServiceResult parsePidData(String xml) {
    String errCode = '-1';
    String errInfo = '';

    try {
      final errCodeMatch = RegExp(r'errCode\s*=\s*"([^"]+)"').firstMatch(xml);
      if (errCodeMatch != null) {
        errCode = errCodeMatch.group(1) ?? '-1';
      }

      final errInfoMatch = RegExp(r'errInfo\s*=\s*"([^"]+)"').firstMatch(xml);
      if (errInfoMatch != null) {
        errInfo = errInfoMatch.group(1) ?? '';
      }

      // Standard RD Service success is errCode == "0"
      final bool isSuccess = (errCode == '0');

      return RdServiceResult(
        isSuccess: isSuccess,
        errCode: errCode,
        errInfo: errInfo.isNotEmpty ? errInfo : (isSuccess ? 'Success' : 'Capture Failed'),
        rawXml: xml,
      );
    } catch (_) {
      return RdServiceResult(
        isSuccess: false,
        errCode: '-1',
        errInfo: 'Failed to parse RD Service XML response.',
        rawXml: xml,
      );
    }
  }
}
