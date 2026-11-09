class EkycSessionModel {
  final String ekycId;
  final String userId;
  final String status;
  final DateTime? createdAt;

  EkycSessionModel({
    required this.ekycId,
    required this.userId,
    required this.status,
    this.createdAt,
  });

  factory EkycSessionModel.fromJson(Map<String, dynamic> json) {
    return EkycSessionModel(
      ekycId: json['ekycId'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      status: json['status'] as String? ?? 'INITIATED',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ekycId': ekycId,
      'userId': userId,
      'status': status,
      'createdAt': createdAt?.toIso8601String(),
    };
  }
}

class UploadImageResponseModel {
  final String ekycId;
  final String slot;
  final String imageUrl;
  final List<String> missingSlots;
  final bool readyToSubmit;

  UploadImageResponseModel({
    required this.ekycId,
    required this.slot,
    required this.imageUrl,
    required this.missingSlots,
    required this.readyToSubmit,
  });

  factory UploadImageResponseModel.fromJson(Map<String, dynamic> json) {
    return UploadImageResponseModel(
      ekycId: json['ekycId'] as String? ?? '',
      slot: json['slot'] as String? ?? '',
      imageUrl: json['imageUrl'] as String? ?? '',
      missingSlots: (json['missingSlots'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      readyToSubmit: json['readyToSubmit'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ekycId': ekycId,
      'slot': slot,
      'imageUrl': imageUrl,
      'missingSlots': missingSlots,
      'readyToSubmit': readyToSubmit,
    };
  }
}
