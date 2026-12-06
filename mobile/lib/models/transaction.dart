import '../features/expense/models/expense_category.dart';

class CounterpartyInfoModel {
  final String? name;
  final String? phoneMasked;
  final String? bankName;
  final String? accountNumberMasked;

  CounterpartyInfoModel({
    this.name,
    this.phoneMasked,
    this.bankName,
    this.accountNumberMasked,
  });

  factory CounterpartyInfoModel.fromJson(Map<String, dynamic> json) {
    return CounterpartyInfoModel(
      name: json['name'] as String?,
      phoneMasked: json['phoneMasked'] as String?,
      bankName: json['bankName'] as String?,
      accountNumberMasked: json['accountNumberMasked'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'phoneMasked': phoneMasked,
      'bankName': bankName,
      'accountNumberMasked': accountNumberMasked,
    };
  }
}

class TransactionModel {
  final String id;
  final String code;
  final String type; // TRANSFER, TOPUP, WITHDRAW
  final String status; // PENDING, SUCCESS, FAILED
  final int amount;
  final int fee;
  final int totalAmount;
  final DateTime? createdAt;
  final DateTime? completedAt;
  final String? failureReason;
  final String? note;
  final CounterpartyInfoModel? counterpartyInfo;
  final ExpenseCategoryModel? category;
  final String? direction; // IN, OUT
  final int? signedAmount;

  TransactionModel({
    required this.id,
    required this.code,
    required this.type,
    required this.status,
    required this.amount,
    required this.fee,
    required this.totalAmount,
    this.createdAt,
    this.completedAt,
    this.failureReason,
    this.note,
    this.counterpartyInfo,
    this.category,
    this.direction,
    this.signedAmount,
  });

  static const _mainWalletInflowTypes = {
    'TOPUP',
    'TERM_DEPOSIT_SETTLE',
    'TAILOC_WITHDRAW',
    'TAILOC_INTEREST',
    'FUND_WITHDRAW',
  };

  bool get isIncome =>
      direction?.toUpperCase() == 'IN' ||
      _mainWalletInflowTypes.contains(type.toUpperCase());

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      type: json['type'] as String? ?? '',
      status: json['status'] as String? ?? '',
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      fee: (json['fee'] as num?)?.toInt() ?? 0,
      totalAmount: (json['totalAmount'] as num?)?.toInt() ?? 0,
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt'] as String) : null,
      completedAt: json['completedAt'] != null ? DateTime.tryParse(json['completedAt'] as String) : null,
      failureReason: json['failureReason'] as String?,
      note: json['note'] as String?,
      counterpartyInfo: json['counterpartyInfo'] != null
          ? CounterpartyInfoModel.fromJson(json['counterpartyInfo'] as Map<String, dynamic>)
          : null,
      category: json['category'] != null
          ? ExpenseCategoryModel.fromJson(json['category'] as Map<String, dynamic>)
          : null,
      direction: json['direction'] as String?,
      signedAmount: (json['signedAmount'] as num?)?.toInt(),
    );
  }
}
