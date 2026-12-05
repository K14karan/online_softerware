
/*
 * Aadhaar API Data:
 * -----------------
 * The API provides the following identity information:
 *
 * - Name
 * - Aadhaar Number (masked)
 * - Date of Birth
 * - Gender
 * - Address
 * - Profile Photo
 * - Mobile Number (masked)
 * - Aadhaar Status
 *
 * Biometric Verification Information:
 * - Fingerprint enrollment/status
 * - Iris enrollment/status
 * - Face verification status
 * - Face image
 * - Face image quality
 * - Liveness verification status
 *
 * Note: Biometric fields represent verification/enrollment
 * metadata only and do not contain actual biometric templates.
 */




import 'dart:convert';
import 'package:http/http.dart' as http;

import 'model/aadharcard.dart';

class AadharRepository {
  static const String baseUrl =
      'https://parikshakavach.com/aadhar.php';

  Future<AadharModel> getAadharDetails() async {
    try {
      final response = await http.get(
        Uri.parse(baseUrl),
      );

      if (response.statusCode != 200) {
        throw Exception(
          'Server error: ${response.statusCode}',
        );
      }

      final Map<String, dynamic> json =
      jsonDecode(response.body);

      if (json['success'] != true) {
        throw Exception(
          'Failed to fetch Aadhaar details',
        );
      }

      final Map<String, dynamic> data =
      Map<String, dynamic>.from(json['data'] ?? {});

      return AadharModel.fromJson(data);
    } catch (e) {
      throw Exception(
        'Unable to load Aadhaar details: $e',
      );
    }
  }
}