class PaymentServiceModel {
  final String id;
  final String code;
  final String name;
  final String category;
  final String? icon;
  final bool isActive;
  final bool bnplSupported;

  PaymentServiceModel({
    required this.id,
    required this.code,
    required this.name,
    required this.category,
    this.icon,
    this.isActive = true,
    this.bnplSupported = true,
  });

  factory PaymentServiceModel.fromJson(Map<String, dynamic> json) {
    return PaymentServiceModel(
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      category: json['category'] as String? ?? '',
      icon: json['icon'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      bnplSupported: json['bnplSupported'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'name': name,
      'category': category,
      'icon': icon,
      'isActive': isActive,
      'bnplSupported': bnplSupported,
    };
  }
}
