import 'bnpl_quote_model.dart';

class BnplRepaymentModel {
  final String repaymentId;
  final String quoteId;
  final int amount;
  final int restoredAvailableLimit;
  final String profileStatus;
  final List<BnplAllocationPreviewModel> allocations;

  BnplRepaymentModel({
    required this.repaymentId,
    required this.quoteId,
    required this.amount,
    required this.restoredAvailableLimit,
    required this.profileStatus,
    required this.allocations,
  });

  factory BnplRepaymentModel.fromJson(Map<String, dynamic> json) {
    final allocList = json['allocations'] as List<dynamic>? ?? [];
    return BnplRepaymentModel(
      repaymentId: json['repaymentId'] as String? ?? '',
      quoteId: json['quoteId'] as String? ?? '',
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      restoredAvailableLimit: (json['restoredAvailableLimit'] as num?)?.toInt() ?? 0,
      profileStatus: json['profileStatus'] as String? ?? 'ACTIVE',
      allocations: allocList
          .map((e) => BnplAllocationPreviewModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'repaymentId': repaymentId,
      'quoteId': quoteId,
      'amount': amount,
      'restoredAvailableLimit': restoredAvailableLimit,
      'profileStatus': profileStatus,
      'allocations': allocations.map((e) => e.toJson()).toList(),
    };
  }
}
