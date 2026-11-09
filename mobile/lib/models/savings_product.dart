class SavingsProductModel {
  final String id;
  final String code;
  final String name;
  final int termDays;
  final double annualRate;
  final double earlyWithdrawRate;
  final int minAmount;
  final int maxAmount;
  final int sortOrder;

  SavingsProductModel({
    required this.id,
    required this.code,
    required this.name,
    required this.termDays,
    required this.annualRate,
    required this.earlyWithdrawRate,
    required this.minAmount,
    required this.maxAmount,
    required this.sortOrder,
  });

  factory SavingsProductModel.fromJson(Map<String, dynamic> json) {
    return SavingsProductModel(
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      termDays: (json['termDays'] as num?)?.toInt() ?? 0,
      annualRate: (json['annualRate'] as num?)?.toDouble() ?? 0.0,
      earlyWithdrawRate: (json['earlyWithdrawRate'] as num?)?.toDouble() ?? 0.001,
      minAmount: (json['minAmount'] as num?)?.toInt() ?? 100000,
      maxAmount: (json['maxAmount'] as num?)?.toInt() ?? 500000000,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  String get ratePercentString => '${(annualRate * 100).toStringAsFixed(2)}%/năm';
  String get earlyRatePercentString => '${(earlyWithdrawRate * 100).toStringAsFixed(2)}%/năm';
}
