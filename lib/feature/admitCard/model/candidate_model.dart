import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/widgets.dart';

class CandidateModel {
  final String image;
  final String name;
  final String rollNo;
  final String category;
  final String gender;
  final String examination;
  final String subject;
  final String dob;
  final String centre;
  final String fatherName;
  final String room;
  final String contact;
  final String reportingTime;
  final String examTime;
  final String? omrcode;

  CandidateModel({
    required this.image,
    required this.name,
    required this.rollNo,
    required this.category,
    required this.gender,
    required this.examination,
    required this.subject,
    required this.dob,
    required this.centre,
    this.fatherName = '',
    required this.room,
    required this.contact,
    required this.reportingTime,
    required this.examTime,
    this.omrcode,
  });

  /// Dynamically resolves candidate image as MemoryImage (Base64) or NetworkImage (URL)
  ImageProvider? getImageProvider() {
    final trimmed = image.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.startsWith("http://") || trimmed.startsWith("https://")) {
      return NetworkImage(trimmed);
    }

    try {
      String cleanBase64 = trimmed;
      if (cleanBase64.contains(',')) {
        cleanBase64 = cleanBase64.split(',').last;
      }
      cleanBase64 = cleanBase64.replaceAll(RegExp(r'\s+'), '');
      final Uint8List bytes = base64Decode(cleanBase64);
      if (bytes.isNotEmpty) {
        return MemoryImage(bytes);
      }
    } catch (e) {
      debugPrint("Could not decode candidate image as Base64: $e");
    }

    return null;
  }

  factory CandidateModel.defaultCandidate() {
    return CandidateModel(
      image: "https://i.pravatar.cc/300",
      name: "Testing Flutter",
      rollNo: "0411026789",
      category: "OBC",
      gender: "Male",
      examination: "ABC Selection Commission",
      subject: "Paper I ",
      dob: "12 March 1998",
      centre: "ABC College, Delhi",
      fatherName: "abc",
      room: "001",
      contact: "46085662585",
      reportingTime: "08:30 AM",
      examTime: "09:00 AM - 11:00 AM",
    );
  }

  factory CandidateModel.fromJson(Map<String, dynamic> json) {
    return CandidateModel(
      image: json['image']?.toString() ??
          json['photo']?.toString() ??
          json['img']?.toString() ??
          json['picture']?.toString() ??
          '',
      name: json['name']?.toString() ??
          json['candidateName']?.toString() ??
          json['candidate_name']?.toString() ??
          '',
      rollNo: json['rollNo']?.toString() ??
          json['roll_no']?.toString() ??
          json['roll']?.toString() ??
          '',
      category: json['category']?.toString() ?? '',
      gender: json['gender']?.toString() ?? '',
      examination: json['examination']?.toString() ??
          json['exam']?.toString() ??
          json['examName']?.toString() ??
          json['exam_name']?.toString() ??
          '',
      subject: json['subject']?.toString() ?? '',
      dob: json['dob']?.toString() ??
          json['dateOfBirth']?.toString() ??
          json['date_of_birth']?.toString() ??
          '',
      centre: json['centre']?.toString() ??
          json['center']?.toString() ??
          json['examCentre']?.toString() ??
          json['centerName']?.toString() ??
          '',
      fatherName: json['Father']?.toString() ??
          json['father']?.toString() ??
          json['fatherName']?.toString() ??
          json['father_name']?.toString() ??
          '',
      room: json['room']?.toString() ??
          json['hallNo']?.toString() ??
          json['hall']?.toString() ??
          '',
      contact: json['contact']?.toString() ??
          json['phone']?.toString() ??
          json['mobile']?.toString() ??
          '',
      reportingTime: json['reportingTime']?.toString() ??
          json['reporting_time']?.toString() ??
          '',
      examTime: json['examTime']?.toString() ??
          json['exam_time']?.toString() ??
          '',
      omrcode: json['omrcode']?.toString() ??
          json['omr_code']?.toString() ??
          json['omrCode']?.toString(),
    );
  }
}
