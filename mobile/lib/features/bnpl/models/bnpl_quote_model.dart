class BnplAllocationPreviewModel {
  final String debtId;
  final String? serviceCode;
  final DateTime dueDate;
  final int principalPaid;
  final int feePaid;
  final int totalPaid;

  BnplAllocationPreviewModel({
    required this.debtId,
    this.serviceCode,
    required this.dueDate,
    required this.principalPaid,
    required this.feePaid,
    required this.totalPaid,
  });

  factory BnplAllocationPreviewModel.fromJson(Map<String, dynamic> json) {
    return BnplAllocationPreviewModel(
      debtId: json['debtId'] as String? ?? '',
      serviceCode: json['serviceCode'] as String?,
      dueDate: json['dueDate'] != null
          ? DateTime.parse(json['dueDate'] as String)
          : DateTime.now(),
      principalPaid: (json['principalPaid'] as num?)?.toInt() ?? 0,
      feePaid: (json['feePaid'] as num?)?.toInt() ?? 0,
      totalPaid: (json['totalPaid'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'debtId': debtId,
      'serviceCode': serviceCode,
      'dueDate': dueDate.toIso8601String(),
      'principalPaid': principalPaid,
      'feePaid': feePaid,
      'totalPaid': totalPaid,
    };
  }
}

class BnplQuoteModel {
  final String quoteId;
  final String method;
  final int requestedAmount;
  final int actualAmount;
  final String debtsHash;
  final DateTime expiresAt;
  final List<BnplAllocationPreviewModel> allocations;

  BnplQuoteModel({
    required this.quoteId,
    required this.method,
    required this.requestedAmount,
    required this.actualAmount,
    required this.debtsHash,
    required this.expiresAt,
    required this.allocations,
  });

  factory BnplQuoteModel.fromJson(Map<String, dynamic> json) {
    final allocList = json['allocations'] as List<dynamic>? ?? [];
    return BnplQuoteModel(
      quoteId: json['quoteId'] as String? ?? '',
      method: json['method'] as String? ?? 'FULL',
      requestedAmount: (json['requestedAmount'] as num?)?.toInt() ?? 0,
      actualAmount: (json['actualAmount'] as num?)?.toInt() ?? 0,
      debtsHash: json['debtsHash'] as String? ?? '',
      expiresAt: json['expiresAt'] != null
          ? DateTime.parse(json['expiresAt'] as String)
          : DateTime.now(),
      allocations: allocList
          .map((e) => BnplAllocationPreviewModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'quoteId': quoteId,
      'method': method,
      'requestedAmount': requestedAmount,
      'actualAmount': actualAmount,
      'debtsHash': debtsHash,
      'expiresAt': expiresAt.toIso8601String(),
      'allocations': allocations.map((e) => e.toJson()).toList(),
    };
  }
}
