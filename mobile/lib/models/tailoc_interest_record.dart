class TailocInterestRecordModel {
  final int id;
  final String accrualDate;
  final int eligibleBalance;
  final double annualRate;
  final double interest;
  final String status;
  final String? creditedMonth;

  TailocInterestRecordModel({
    required this.id,
    required this.accrualDate,
    required this.eligibleBalance,
    required this.annualRate,
    required this.interest,
    required this.status,
    this.creditedMonth,
  });

  factory TailocInterestRecordModel.fromJson(Map<String, dynamic> json) {
    return TailocInterestRecordModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      accrualDate: json['accrualDate'] as String? ?? '',
      eligibleBalance: (json['eligibleBalance'] as num?)?.toInt() ?? 0,
      annualRate: (json['annualRate'] as num?)?.toDouble() ?? 0.0,
      interest: (json['interest'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] as String? ?? 'ACCRUED',
      creditedMonth: json['creditedMonth'] as String?,
    );
  }

  bool get isCredited => status == 'CREDITED';
}
