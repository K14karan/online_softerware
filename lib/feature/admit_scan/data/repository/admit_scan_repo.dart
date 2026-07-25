//
// import '../model/candidate_model.dart';
//
// class AdmitScanRepository {
//   final AdmitScanApi api;
//
//   AdmitScanRepository({
//     required this.api,
//   });
//
//   Future<CandidateModel> verifyQRCode(String qrCode) async {
//     try {
//       final response = await api.verifyQRCode(qrCode);
//
//       return CandidateModel.fromJson(response);
//     } catch (e) {
//       rethrow;
//     }
//   }
// }
import '../model/candidate_model.dart';

class AdmitScanRepository {
  Future<CandidateModel> verifyQRCode(String qrCode) async {
    await Future.delayed(const Duration(seconds: 1));

    return CandidateModel(
      id: "1",
      name: "Pankaj Kumar Bharti",
      rollNo: qrCode,
      category: "OBC",
      gender: "Male",
      examination: "UPSC Civil Services Prelims 2026",
      subject: "General Studies Paper I & II",
      dob: "12 March 1998",
      centre: "Government Polytechnic College, Delhi",
      room: "Room 204 - Block B",
      contact: "+91 9876543210",
      reportingTime: "08:30 AM",
      examTime: "09:00 AM - 11:00 AM",
      image: "https://i.pravatar.cc/300",
    );
  }
}