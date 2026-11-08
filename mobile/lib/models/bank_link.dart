class BankLinkModel {
  final String id;
  final String bankId;
  final String? bankCode;
  final String? bankName;
  final String? logoUrl;
  final String accountNumberMasked;
  final String accountHolderName;
  final String status;
  final DateTime? linkedAt;

  BankLinkModel({
    required this.id,
    required this.bankId,
    this.bankCode,
    this.bankName,
    this.logoUrl,
    required this.accountNumberMasked,
    required this.accountHolderName,
    required this.status,
    this.linkedAt,
  });

  factory BankLinkModel.fromJson(Map<String, dynamic> json) {
    return BankLinkModel(
      id: json['id'] as String? ?? '',
      bankId: json['bankId'] as String? ?? '',
      bankCode: json['bankCode'] as String?,
      bankName: json['bankName'] as String?,
      logoUrl: json['logoUrl'] as String?,
      accountNumberMasked: json['accountNumberMasked'] as String? ?? '',
      accountHolderName: json['accountHolderName'] as String? ?? '',
      status: json['status'] as String? ?? 'ACTIVE',
      linkedAt: json['linkedAt'] != null ? DateTime.tryParse(json['linkedAt'] as String) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'bankId': bankId,
      'bankCode': bankCode,
      'bankName': bankName,
      'logoUrl': logoUrl,
      'accountNumberMasked': accountNumberMasked,
      'accountHolderName': accountHolderName,
      'status': status,
      'linkedAt': linkedAt?.toIso8601String(),
    };
  }
}
