class BankLinkVerifyResponse {
  final String verificationId;
  final String challengeId;
  final String accountHolderNameMasked;
  final String accountNumberMasked;
  final DateTime? expiresAt;

  BankLinkVerifyResponse({
    required this.verificationId,
    required this.challengeId,
    required this.accountHolderNameMasked,
    required this.accountNumberMasked,
    this.expiresAt,
  });

  factory BankLinkVerifyResponse.fromJson(Map<String, dynamic> json) {
    return BankLinkVerifyResponse(
      verificationId: json['verificationId'] as String? ?? '',
      challengeId: json['challengeId'] as String? ?? '',
      accountHolderNameMasked: json['accountHolderNameMasked'] as String? ?? '',
      accountNumberMasked: json['accountNumberMasked'] as String? ?? '',
      expiresAt: json['expiresAt'] != null ? DateTime.tryParse(json['expiresAt'] as String) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'verificationId': verificationId,
      'challengeId': challengeId,
      'accountHolderNameMasked': accountHolderNameMasked,
      'accountNumberMasked': accountNumberMasked,
      'expiresAt': expiresAt?.toIso8601String(),
    };
  }
}
