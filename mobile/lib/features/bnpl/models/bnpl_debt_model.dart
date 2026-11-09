class BnplDebtModel {
  final String id;
  final String profileId;
  final String userId;
  final int originalAmount;
  final int remainingAmount;
  final int feeAmount;
  final int feePaid;
  final int totalRemaining;
  final String? transactionId;
  final String? serviceCode;
  final String? billingCycle;
  final DateTime dueDate;
  final String status;
  final bool isOverdue;
  final DateTime? paidAt;
  final DateTime? createdAt;

  BnplDebtModel({
    required this.id,
    required this.profileId,
    required this.userId,
    required this.originalAmount,
    required this.remainingAmount,
    this.feeAmount = 0,
    this.feePaid = 0,
    required this.totalRemaining,
    this.transactionId,
    this.serviceCode,
    this.billingCycle,
    required this.dueDate,
    required this.status,
    this.isOverdue = false,
    this.paidAt,
    this.createdAt,
  });

  bool get isPaid => status == 'PAID' || remainingAmount == 0;

  factory BnplDebtModel.fromJson(Map<String, dynamic> json) {
    return BnplDebtModel(
      id: json['id'] as String? ?? '',
      profileId: json['profileId'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      originalAmount: (json['originalAmount'] as num?)?.toInt() ?? 0,
      remainingAmount: (json['remainingAmount'] as num?)?.toInt() ?? 0,
      feeAmount: (json['feeAmount'] as num?)?.toInt() ?? 0,
      feePaid: (json['feePaid'] as num?)?.toInt() ?? 0,
      totalRemaining: (json['totalRemaining'] as num?)?.toInt() ?? 0,
      transactionId: json['transactionId'] as String?,
      serviceCode: json['serviceCode'] as String?,
      billingCycle: json['billingCycle'] as String?,
      dueDate: json['dueDate'] != null
          ? DateTime.parse(json['dueDate'] as String)
          : DateTime.now(),
      status: json['status'] as String? ?? 'ACTIVE',
      isOverdue: json['isOverdue'] as bool? ?? false,
      paidAt: json['paidAt'] != null
          ? DateTime.tryParse(json['paidAt'] as String)
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'profileId': profileId,
      'userId': userId,
      'originalAmount': originalAmount,
      'remainingAmount': remainingAmount,
      'feeAmount': feeAmount,
      'feePaid': feePaid,
      'totalRemaining': totalRemaining,
      'transactionId': transactionId,
      'serviceCode': serviceCode,
      'billingCycle': billingCycle,
      'dueDate': dueDate.toIso8601String(),
      'status': status,
      'isOverdue': isOverdue,
      'paidAt': paidAt?.toIso8601String(),
      'createdAt': createdAt?.toIso8601String(),
    };
  }
}
