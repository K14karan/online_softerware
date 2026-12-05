class AdmitCardModel {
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

  AdmitCardModel({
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

  factory AdmitCardModel.fromJson(Map<String, dynamic> json) {
    return AdmitCardModel(
      image: json['image'] ?? '',
      name: json['name'] ?? '',
      rollNo: json['rollNo'] ?? '',
      category: json['category'] ?? '',
      gender: json['gender'] ?? '',
      examination: json['examination'] ?? '',
      subject: json['subject'] ?? '',
      dob: json['dob'] ?? '',
      centre: json['centre'] ?? '',
      room: json['room'] ?? '',
      contact: json['contact'] ?? '',
      reportingTime: json['reportingTime'] ?? '',
      examTime: json['examTime'] ?? '',
    );
  }
}