class BankModel {
  final String id;
  final String code;
  final String name;
  final String? logoUrl;
  final bool isSupported;
  final int sortOrder;

  BankModel({
    required this.id,
    required this.code,
    required this.name,
    this.logoUrl,
    required this.isSupported,
    required this.sortOrder,
  });

  factory BankModel.fromJson(Map<String, dynamic> json) {
    return BankModel(
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      logoUrl: json['logoUrl'] as String?,
      isSupported: json['isSupported'] as bool? ?? true,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'name': name,
      'logoUrl': logoUrl,
      'isSupported': isSupported,
      'sortOrder': sortOrder,
    };
  }
}
