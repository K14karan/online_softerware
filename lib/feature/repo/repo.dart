import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:online_exam/feature/repo/model/model.dart';
/*
 * Admit Card API Data:
 * --------------------
 * The API provides the following examination information:
 *
 * - Candidate Name
 * - Roll Number
 * - Category
 * - Gender
 * - Examination Name
 * - Subject / Paper
 * - Date of Birth
 * - Examination Centre
 * - Examination Room
 * - Contact Number
 * - Reporting Time
 * - Examination Time
 * - Candidate Photo
 *
 * Note: The API provides mock/test examination data for
 * demonstration and development purposes.
 */


class AdmitCardRepository {
  static const String baseUrl =
      'https://parikshakavach.com/api.php';

  Future<AdmitCardModel> getAdmitCard() async {
    try {
      final response = await http.get(
        Uri.parse(baseUrl),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data =
        jsonDecode(response.body);

        return AdmitCardModel.fromJson(data);
      } else {
        throw Exception(
          'Failed to load admit card: ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('Something went wrong: $e');
    }
  }
}