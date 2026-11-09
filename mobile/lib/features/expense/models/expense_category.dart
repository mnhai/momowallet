class ExpenseCategoryModel {
  final String id;
  final String code;
  final String nameVi;
  final String nameEn;
  final String? icon;
  final int sortOrder;

  ExpenseCategoryModel({
    required this.id,
    required this.code,
    required this.nameVi,
    required this.nameEn,
    this.icon,
    this.sortOrder = 0,
  });

  factory ExpenseCategoryModel.fromJson(Map<String, dynamic> json) {
    return ExpenseCategoryModel(
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      nameVi: json['nameVi'] as String? ?? '',
      nameEn: json['nameEn'] as String? ?? '',
      icon: json['icon'] as String?,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'nameVi': nameVi,
      'nameEn': nameEn,
      'icon': icon,
      'sortOrder': sortOrder,
    };
  }
}
