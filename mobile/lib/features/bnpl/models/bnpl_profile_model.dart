class BnplProfileModel {
  final String id;
  final String userId;
  final int creditLimit;
  final int availableLimit;
  final int usedLimit;
  final String status;
  final int billingDay;
  final int dueDay;
  final String termsVersion;
  final DateTime? termsAcceptedAt;
  final DateTime? restrictedSince;

  BnplProfileModel({
    required this.id,
    required this.userId,
    required this.creditLimit,
    required this.availableLimit,
    required this.usedLimit,
    required this.status,
    required this.billingDay,
    required this.dueDay,
    this.termsVersion = '1.0',
    this.termsAcceptedAt,
    this.restrictedSince,
  });

  bool get isActive => status == 'ACTIVE';
  bool get isRestricted => status == 'RESTRICTED';

  factory BnplProfileModel.fromJson(Map<String, dynamic> json) {
    return BnplProfileModel(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      creditLimit: (json['creditLimit'] as num?)?.toInt() ?? 2000000,
      availableLimit: (json['availableLimit'] as num?)?.toInt() ?? 2000000,
      usedLimit: (json['usedLimit'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? 'ACTIVE',
      billingDay: (json['billingDay'] as num?)?.toInt() ?? 1,
      dueDay: (json['dueDay'] as num?)?.toInt() ?? 10,
      termsVersion: json['termsVersion'] as String? ?? '1.0',
      termsAcceptedAt: json['termsAcceptedAt'] != null
          ? DateTime.tryParse(json['termsAcceptedAt'] as String)
          : null,
      restrictedSince: json['restrictedSince'] != null
          ? DateTime.tryParse(json['restrictedSince'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'creditLimit': creditLimit,
      'availableLimit': availableLimit,
      'usedLimit': usedLimit,
      'status': status,
      'billingDay': billingDay,
      'dueDay': dueDay,
      'termsVersion': termsVersion,
      'termsAcceptedAt': termsAcceptedAt?.toIso8601String(),
      'restrictedSince': restrictedSince?.toIso8601String(),
    };
  }
}
