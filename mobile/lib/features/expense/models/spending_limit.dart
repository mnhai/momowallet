class SpendingLimitModel {
  final String id;
  final int amount;
  final String periodType; // WEEK, MONTH, CUSTOM
  final String startDate;
  final String endDate;
  final String status; // ACTIVE, ENDED, CANCELLED
  final int spentInPeriod;
  final int remainingAmount;
  final double percentage;
  final List<int> alerts;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  SpendingLimitModel({
    required this.id,
    required this.amount,
    required this.periodType,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.spentInPeriod,
    required this.remainingAmount,
    required this.percentage,
    required this.alerts,
    this.createdAt,
    this.updatedAt,
  });

  factory SpendingLimitModel.fromJson(Map<String, dynamic> json) {
    return SpendingLimitModel(
      id: json['id'] as String? ?? '',
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      periodType: json['periodType'] as String? ?? 'MONTH',
      startDate: json['startDate'] as String? ?? '',
      endDate: json['endDate'] as String? ?? '',
      status: json['status'] as String? ?? 'ACTIVE',
      spentInPeriod: (json['spentInPeriod'] as num?)?.toInt() ?? 0,
      remainingAmount: (json['remainingAmount'] as num?)?.toInt() ?? 0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
      alerts: (json['alerts'] as List<dynamic>?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          [],
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'amount': amount,
      'periodType': periodType,
      'startDate': startDate,
      'endDate': endDate,
      'status': status,
      'spentInPeriod': spentInPeriod,
      'remainingAmount': remainingAmount,
      'percentage': percentage,
      'alerts': alerts,
    };
  }
}

class SpendingLimitPreviewModel {
  final int amount;
  final String periodType;
  final String startDate;
  final String endDate;
  final int spentInPeriod;
  final int remainingAmount;
  final double percentage;
  final bool isExceeded;
  final bool isWarning;

  SpendingLimitPreviewModel({
    required this.amount,
    required this.periodType,
    required this.startDate,
    required this.endDate,
    required this.spentInPeriod,
    required this.remainingAmount,
    required this.percentage,
    required this.isExceeded,
    required this.isWarning,
  });

  factory SpendingLimitPreviewModel.fromJson(Map<String, dynamic> json) {
    return SpendingLimitPreviewModel(
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      periodType: json['periodType'] as String? ?? 'MONTH',
      startDate: json['startDate'] as String? ?? '',
      endDate: json['endDate'] as String? ?? '',
      spentInPeriod: (json['spentInPeriod'] as num?)?.toInt() ?? 0,
      remainingAmount: (json['remainingAmount'] as num?)?.toInt() ?? 0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
      isExceeded: json['isExceeded'] as bool? ?? false,
      isWarning: json['isWarning'] as bool? ?? false,
    );
  }
}
