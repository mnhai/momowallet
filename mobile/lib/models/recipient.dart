class RecipientModel {
  final String recipientId;
  final String fullName;
  final String phoneMasked;

  RecipientModel({
    required this.recipientId,
    required this.fullName,
    required this.phoneMasked,
  });

  factory RecipientModel.fromJson(Map<String, dynamic> json) {
    return RecipientModel(
      recipientId: json['recipientId'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      phoneMasked: json['phoneMasked'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'recipientId': recipientId,
      'fullName': fullName,
      'phoneMasked': phoneMasked,
    };
  }
}
