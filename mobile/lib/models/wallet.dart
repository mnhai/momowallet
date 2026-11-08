class WalletModel {
  final String id;
  final int balance;
  final int heldBalance;
  final int availableBalance;
  final String currency;
  final String status;

  WalletModel({
    required this.id,
    required this.balance,
    required this.heldBalance,
    required this.availableBalance,
    required this.currency,
    required this.status,
  });

  factory WalletModel.fromJson(Map<String, dynamic> json) {
    return WalletModel(
      id: json['id'] as String? ?? '',
      balance: (json['balance'] as num?)?.toInt() ?? 0,
      heldBalance: (json['heldBalance'] as num?)?.toInt() ?? 0,
      availableBalance: (json['availableBalance'] as num?)?.toInt() ?? 0,
      currency: json['currency'] as String? ?? 'VND',
      status: json['status'] as String? ?? 'ACTIVE',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'balance': balance,
      'heldBalance': heldBalance,
      'availableBalance': availableBalance,
      'currency': currency,
      'status': status,
    };
  }

  WalletModel copyWith({
    String? id,
    int? balance,
    int? heldBalance,
    int? availableBalance,
    String? currency,
    String? status,
  }) {
    return WalletModel(
      id: id ?? this.id,
      balance: balance ?? this.balance,
      heldBalance: heldBalance ?? this.heldBalance,
      availableBalance: availableBalance ?? this.availableBalance,
      currency: currency ?? this.currency,
      status: status ?? this.status,
    );
  }
}
