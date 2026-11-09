class TailocAccountModel {
  final String tailocAccountId;
  final String accountId;
  final int balance;
  final double annualRate;
  final double accruedInterestUncredited;
  final double totalInterestCredited;
  final int estimatedTodayInterest;
  final String status;

  TailocAccountModel({
    required this.tailocAccountId,
    required this.accountId,
    required this.balance,
    required this.annualRate,
    required this.accruedInterestUncredited,
    required this.totalInterestCredited,
    required this.estimatedTodayInterest,
    required this.status,
  });

  factory TailocAccountModel.fromJson(Map<String, dynamic> json) {
    return TailocAccountModel(
      tailocAccountId: json['tailocAccountId'] as String? ?? '',
      accountId: json['accountId'] as String? ?? '',
      balance: (json['balance'] as num?)?.toInt() ?? 0,
      annualRate: (json['annualRate'] as num?)?.toDouble() ?? 0.01,
      accruedInterestUncredited: (json['accruedInterestUncredited'] as num?)?.toDouble() ?? 0.0,
      totalInterestCredited: (json['totalInterestCredited'] as num?)?.toDouble() ?? 0.0,
      estimatedTodayInterest: (json['estimatedTodayInterest'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? 'ACTIVE',
    );
  }

  bool get isActive => status == 'ACTIVE';
  String get ratePercentString => '${(annualRate * 100).toStringAsFixed(2)}%/năm';
}
