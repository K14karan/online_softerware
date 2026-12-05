

class AadharAddress {
  final String house;
  final String street;
  final String locality;
  final String city;
  final String district;
  final String state;
  final String pincode;
  final String country;

  AadharAddress({
    required this.house,
    required this.street,
    required this.locality,
    required this.city,
    required this.district,
    required this.state,
    required this.pincode,
    required this.country,
  });

  factory AadharAddress.fromJson(Map<String, dynamic> json) {
    return AadharAddress(
      house: json['house'] ?? '',
      street: json['street'] ?? '',
      locality: json['locality'] ?? '',
      city: json['city'] ?? '',
      district: json['district'] ?? '',
      state: json['state'] ?? '',
      pincode: json['pincode'] ?? '',
      country: json['country'] ?? '',
    );
  }
}



class AadharModel {
  final String name;
  final String aadhaarNumber;
  final String dob;
  final String gender;
  final AadharAddress address;
  final String photo;
  final String mobile;
  final String status;
  final FingerprintInfo fingerprint;
  final IrisInfo iris;
  final FaceInfo face;

  AadharModel({
    required this.name,
    required this.aadhaarNumber,
    required this.dob,
    required this.gender,
    required this.address,
    required this.photo,
    required this.mobile,
    required this.status,
    required this.fingerprint,
    required this.iris,
    required this.face,
  });

  factory AadharModel.fromJson(Map<String, dynamic> json) {
    return AadharModel(
      name: json['name'] ?? '',
      aadhaarNumber: json['aadhaarNumber'] ?? '',
      dob: json['dob'] ?? '',
      gender: json['gender'] ?? '',
      address: AadharAddress.fromJson(
        json['address'] ?? {},
      ),
      photo: json['photo'] ?? '',
      mobile: json['mobile'] ?? '',
      status: json['status'] ?? '',
      fingerprint: FingerprintInfo.fromJson(
        json['fingerprint'] ?? {},
      ),
      iris: IrisInfo.fromJson(
        json['iris'] ?? {},
      ),
      face: FaceInfo.fromJson(
        json['face'] ?? {},
      ),
    );
  }
}
class FingerprintInfo {
  final bool enrolled;
  final String leftThumb;
  final String leftIndex;
  final String rightThumb;
  final String rightIndex;
  final String quality;

  FingerprintInfo({
    required this.enrolled,
    required this.leftThumb,
    required this.leftIndex,
    required this.rightThumb,
    required this.rightIndex,
    required this.quality,
  });

  factory FingerprintInfo.fromJson(Map<String, dynamic> json) {
    return FingerprintInfo(
      enrolled: json['enrolled'] ?? false,
      leftThumb: json['leftThumb'] ?? '',
      leftIndex: json['leftIndex'] ?? '',
      rightThumb: json['rightThumb'] ?? '',
      rightIndex: json['rightIndex'] ?? '',
      quality: json['quality'] ?? '',
    );
  }
}class IrisInfo {
  final bool enrolled;
  final String leftEye;
  final String rightEye;
  final String quality;

  IrisInfo({
    required this.enrolled,
    required this.leftEye,
    required this.rightEye,
    required this.quality,
  });

  factory IrisInfo.fromJson(Map<String, dynamic> json) {
    return IrisInfo(
      enrolled: json['enrolled'] ?? false,
      leftEye: json['leftEye'] ?? '',
      rightEye: json['rightEye'] ?? '',
      quality: json['quality'] ?? '',
    );
  }
}class FaceInfo {
  final bool enrolled;
  final String verificationStatus;
  final String image;
  final String quality;
  final String liveness;

  FaceInfo({
    required this.enrolled,
    required this.verificationStatus,
    required this.image,
    required this.quality,
    required this.liveness,
  });

  factory FaceInfo.fromJson(Map<String, dynamic> json) {
    return FaceInfo(
      enrolled: json['enrolled'] ?? false,
      verificationStatus:
      json['verificationStatus'] ?? '',
      image: json['image'] ?? '',
      quality: json['quality'] ?? '',
      liveness: json['liveness'] ?? '',
    );
  }
}