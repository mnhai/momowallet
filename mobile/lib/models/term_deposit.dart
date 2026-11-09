class TermDepositModel {
  final String id;
  final String userId;
  final String accountId;
  final String productCode;
  final int termDays;
  final double annualRate;
  final double earlyWithdrawRate;
  final int principalInitial;
  final int principalRemaining;
  final int interestPaidTotal;
  final String openedAt;
  final String maturityDate;
  final String status;
  final int expectedInterest;
  final int interimInterestToday;
  final String displayStatus;
  final String? openTransactionId;
  final String? closedAt;

  TermDepositModel({
    required this.id,
    required this.userId,
    required this.accountId,
    required this.productCode,
    required this.termDays,
    required this.annualRate,
    required this.earlyWithdrawRate,
    required this.principalInitial,
    required this.principalRemaining,
    required this.interestPaidTotal,
    required this.openedAt,
    required this.maturityDate,
    required this.status,
    required this.expectedInterest,
    required this.interimInterestToday,
    required this.displayStatus,
    this.openTransactionId,
    this.closedAt,
  });

  factory TermDepositModel.fromJson(Map<String, dynamic> json) {
    return TermDepositModel(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      accountId: json['accountId'] as String? ?? '',
      productCode: json['productCode'] as String? ?? '',
      termDays: (json['termDays'] as num?)?.toInt() ?? 0,
      annualRate: (json['annualRate'] as num?)?.toDouble() ?? 0.0,
      earlyWithdrawRate: (json['earlyWithdrawRate'] as num?)?.toDouble() ?? 0.001,
      principalInitial: (json['principalInitial'] as num?)?.toInt() ?? 0,
      principalRemaining: (json['principalRemaining'] as num?)?.toInt() ?? 0,
      interestPaidTotal: (json['interestPaidTotal'] as num?)?.toInt() ?? 0,
      openedAt: json['openedAt'] as String? ?? '',
      maturityDate: json['maturityDate'] as String? ?? '',
      status: json['status'] as String? ?? 'ACTIVE',
      expectedInterest: (json['expectedInterest'] as num?)?.toInt() ?? 0,
      interimInterestToday: (json['interimInterestToday'] as num?)?.toInt() ?? 0,
      displayStatus: json['displayStatus'] as String? ?? 'Đang gửi',
      openTransactionId: json['openTransactionId'] as String?,
      closedAt: json['closedAt'] as String?,
    );
  }

  bool get isActive => status == 'ACTIVE';
  bool get isClosed => status == 'CLOSED';
}

class TermDepositPreviewModel {
  final String productCode;
  final String productName;
  final int amount;
  final double annualRate;
  final double earlyWithdrawRate;
  final int termDays;
  final String openDate;
  final String maturityDate;
  final int expectedInterest;

  TermDepositPreviewModel({
    required this.productCode,
    required this.productName,
    required this.amount,
    required this.annualRate,
    required this.earlyWithdrawRate,
    required this.termDays,
    required this.openDate,
    required this.maturityDate,
    required this.expectedInterest,
  });

  factory TermDepositPreviewModel.fromJson(Map<String, dynamic> json) {
    return TermDepositPreviewModel(
      productCode: json['productCode'] as String? ?? '',
      productName: json['productName'] as String? ?? '',
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      annualRate: (json['annualRate'] as num?)?.toDouble() ?? 0.0,
      earlyWithdrawRate: (json['earlyWithdrawRate'] as num?)?.toDouble() ?? 0.001,
      termDays: (json['termDays'] as num?)?.toInt() ?? 0,
      openDate: json['openDate'] as String? ?? '',
      maturityDate: json['maturityDate'] as String? ?? '',
      expectedInterest: (json['expectedInterest'] as num?)?.toInt() ?? 0,
    );
  }
}

class TermDepositSettlePreviewModel {
  final String depositId;
  final int principalRemaining;
  final int settleAmount;
  final bool isEarly;
  final double appliedRate;
  final int daysElapsed;
  final int interest;
  final int payout;
  final int remainingAfter;
  final String? warning;

  TermDepositSettlePreviewModel({
    required this.depositId,
    required this.principalRemaining,
    required this.settleAmount,
    required this.isEarly,
    required this.appliedRate,
    required this.daysElapsed,
    required this.interest,
    required this.payout,
    required this.remainingAfter,
    this.warning,
  });

  factory TermDepositSettlePreviewModel.fromJson(Map<String, dynamic> json) {
    return TermDepositSettlePreviewModel(
      depositId: json['depositId'] as String? ?? '',
      principalRemaining: (json['principalRemaining'] as num?)?.toInt() ?? 0,
      settleAmount: (json['settleAmount'] as num?)?.toInt() ?? 0,
      isEarly: json['isEarly'] as bool? ?? false,
      appliedRate: (json['appliedRate'] as num?)?.toDouble() ?? 0.0,
      daysElapsed: (json['daysElapsed'] as num?)?.toInt() ?? 0,
      interest: (json['interest'] as num?)?.toInt() ?? 0,
      payout: (json['payout'] as num?)?.toInt() ?? 0,
      remainingAfter: (json['remainingAfter'] as num?)?.toInt() ?? 0,
      warning: json['warning'] as String?,
    );
  }
}

class TermDepositSettleModel {
  final String transactionId;
  final String transactionCode;
  final String depositId;
  final int principalSettled;
  final int interestPaid;
  final int totalPayout;
  final int principalRemainingAfter;
  final String status;
  final String completedAt;

  TermDepositSettleModel({
    required this.transactionId,
    required this.transactionCode,
    required this.depositId,
    required this.principalSettled,
    required this.interestPaid,
    required this.totalPayout,
    required this.principalRemainingAfter,
    required this.status,
    required this.completedAt,
  });

  factory TermDepositSettleModel.fromJson(Map<String, dynamic> json) {
    return TermDepositSettleModel(
      transactionId: json['transactionId'] as String? ?? '',
      transactionCode: json['transactionCode'] as String? ?? '',
      depositId: json['depositId'] as String? ?? '',
      principalSettled: (json['principalSettled'] as num?)?.toInt() ?? 0,
      interestPaid: (json['interestPaid'] as num?)?.toInt() ?? 0,
      totalPayout: (json['totalPayout'] as num?)?.toInt() ?? 0,
      principalRemainingAfter: (json['principalRemainingAfter'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? '',
      completedAt: json['completedAt'] as String? ?? '',
    );
  }
}
