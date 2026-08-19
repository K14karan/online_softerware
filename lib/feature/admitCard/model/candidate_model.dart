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
  final String room;
  final String contact;
  final String reportingTime;
  final String examTime;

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
    required this.room,
    required this.contact,
    required this.reportingTime,
    required this.examTime,
  });

  factory CandidateModel.defaultCandidate() {
    return CandidateModel(
      image: "https://i.pravatar.cc/300",
      name: "Testing Flutter",
      rollNo: "0411026789",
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
    );
  }

  factory CandidateModel.fromJson(Map<String, dynamic> json) {
    return CandidateModel(
      image: json['image']?.toString() ?? 'https://i.pravatar.cc/300',
      name: json['name']?.toString() ?? '',
      rollNo:
          json['rollNo']?.toString() ??
          json['roll_no']?.toString() ??
          json['roll']?.toString() ??
          '',
      category: json['category']?.toString() ?? '',
      gender: json['gender']?.toString() ?? '',
      examination:
          json['examination']?.toString() ?? json['exam']?.toString() ?? '',
      subject: json['subject']?.toString() ?? '',
      dob:
          json['dob']?.toString() ??
          json['dateOfBirth']?.toString() ??
          json['date_of_birth']?.toString() ??
          '',
      centre: json['centre']?.toString() ?? json['center']?.toString() ?? '',
      room: json['room']?.toString() ?? '',
      contact: json['contact']?.toString() ?? json['phone']?.toString() ?? '',
      reportingTime:
          json['reportingTime']?.toString() ??
          json['reporting_time']?.toString() ??
          '',
      examTime:
          json['examTime']?.toString() ?? json['exam_time']?.toString() ?? '',
    );
  }
}
