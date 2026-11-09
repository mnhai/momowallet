class EkycProfileModel {
  final String id;
  final String userId;
  final String? idCardNumber;
  final String? fullName;
  final String? dateOfBirth;
  final String? gender;
  final String? address;
  final String? frontImageUrl;
  final String? backImageUrl;
  final String? selfieImageUrl;
  final String status;
  final String? rejectionReason;
  final DateTime? verifiedAt;

  EkycProfileModel({
    required this.id,
    required this.userId,
    this.idCardNumber,
    this.fullName,
    this.dateOfBirth,
    this.gender,
    this.address,
    this.frontImageUrl,
    this.backImageUrl,
    this.selfieImageUrl,
    required this.status,
    this.rejectionReason,
    this.verifiedAt,
  });

  bool get isVerified => status == 'VERIFIED';
  bool get isRejected => status == 'REJECTED';
  bool get isInitiated => status == 'INITIATED';

  factory EkycProfileModel.fromJson(Map<String, dynamic> json) {
    return EkycProfileModel(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      idCardNumber: json['idCardNumber'] as String?,
      fullName: json['fullName'] as String?,
      dateOfBirth: json['dateOfBirth'] as String?,
      gender: json['gender'] as String?,
      address: json['address'] as String?,
      frontImageUrl: json['frontImageUrl'] as String?,
      backImageUrl: json['backImageUrl'] as String?,
      selfieImageUrl: json['selfieImageUrl'] as String?,
      status: json['status'] as String? ?? 'INITIATED',
      rejectionReason: json['rejectionReason'] as String?,
      verifiedAt: json['verifiedAt'] != null
          ? DateTime.tryParse(json['verifiedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'idCardNumber': idCardNumber,
      'fullName': fullName,
      'dateOfBirth': dateOfBirth,
      'gender': gender,
      'address': address,
      'frontImageUrl': frontImageUrl,
      'backImageUrl': backImageUrl,
      'selfieImageUrl': selfieImageUrl,
      'status': status,
      'rejectionReason': rejectionReason,
      'verifiedAt': verifiedAt?.toIso8601String(),
    };
  }
}
