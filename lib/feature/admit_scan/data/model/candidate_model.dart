class CandidateModel {
  final String id;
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
  final String image;

  CandidateModel({
    required this.id,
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
    required this.image,
  });

  factory CandidateModel.fromJson(Map<String, dynamic> json) {
    return CandidateModel(
      id: json["_id"] ?? "",
      name: json["name"] ?? "",
      rollNo: json["rollNo"] ?? "",
      category: json["category"] ?? "",
      gender: json["gender"] ?? "",
      examination: json["examination"] ?? "",
      subject: json["subject"] ?? "",
      dob: json["dob"] ?? "",
      centre: json["centre"] ?? "",
      room: json["room"] ?? "",
      contact: json["contact"] ?? "",
      reportingTime: json["reportingTime"] ?? "",
      examTime: json["examTime"] ?? "",
      image: json["image"] ?? "",
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "_id": id,
      "name": name,
      "rollNo": rollNo,
      "category": category,
      "gender": gender,
      "examination": examination,
      "subject": subject,
      "dob": dob,
      "centre": centre,
      "room": room,
      "contact": contact,
      "reportingTime": reportingTime,
      "examTime": examTime,
      "image": image,
    };
  }
}