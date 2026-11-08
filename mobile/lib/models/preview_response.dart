class PreviewResponseModel {
  final int amount;
  final int fee;
  final int totalAmount;
  final int? availableBalance;
  final int? availableBalanceAfter;
  final String? receiverName;
  final String? recipientPhone;
  final String? bankName;
  final String? accountNumberMasked;

  PreviewResponseModel({
    required this.amount,
    required this.fee,
    required this.totalAmount,
    this.availableBalance,
    this.availableBalanceAfter,
    this.receiverName,
    this.recipientPhone,
    this.bankName,
    this.accountNumberMasked,
  });

  factory PreviewResponseModel.fromJson(Map<String, dynamic> json) {
    return PreviewResponseModel(
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      fee: (json['fee'] as num?)?.toInt() ?? 0,
      totalAmount: (json['totalAmount'] as num?)?.toInt() ?? 0,
      availableBalance: (json['availableBalance'] as num?)?.toInt(),
      availableBalanceAfter: (json['availableBalanceAfter'] as num?)?.toInt(),
      receiverName: json['receiverName'] as String?,
      recipientPhone: json['recipientPhone'] as String?,
      bankName: json['bankName'] as String?,
      accountNumberMasked: json['accountNumberMasked'] as String?,
    );
  }
}
