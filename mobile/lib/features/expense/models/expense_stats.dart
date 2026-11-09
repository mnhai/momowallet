class CategoryExpenseStatModel {
  final String? categoryId;
  final String code;
  final String nameVi;
  final String nameEn;
  final String? icon;
  final int amount;
  final double percentage;
  final int transactionCount;

  CategoryExpenseStatModel({
    this.categoryId,
    required this.code,
    required this.nameVi,
    required this.nameEn,
    this.icon,
    required this.amount,
    required this.percentage,
    required this.transactionCount,
  });

  factory CategoryExpenseStatModel.fromJson(Map<String, dynamic> json) {
    return CategoryExpenseStatModel(
      categoryId: json['categoryId'] as String?,
      code: json['code'] as String? ?? 'UNCATEGORIZED',
      nameVi: json['nameVi'] as String? ?? 'Chưa phân loại',
      nameEn: json['nameEn'] as String? ?? 'Uncategorized',
      icon: json['icon'] as String?,
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
      transactionCount: (json['transactionCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'categoryId': categoryId,
      'code': code,
      'nameVi': nameVi,
      'nameEn': nameEn,
      'icon': icon,
      'amount': amount,
      'percentage': percentage,
      'transactionCount': transactionCount,
    };
  }
}

class DailyExpenseStatModel {
  final String date;
  final int expense;
  final int income;

  DailyExpenseStatModel({
    required this.date,
    required this.expense,
    required this.income,
  });

  factory DailyExpenseStatModel.fromJson(Map<String, dynamic> json) {
    return DailyExpenseStatModel(
      date: json['date'] as String? ?? '',
      expense: (json['expense'] as num?)?.toInt() ?? 0,
      income: (json['income'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date,
      'expense': expense,
      'income': income,
    };
  }
}

class ExpenseStatsModel {
  final String startDate;
  final String endDate;
  final int totalExpense;
  final int totalIncome;
  final int netCashflow;
  final List<CategoryExpenseStatModel> byCategory;
  final List<DailyExpenseStatModel> dailyStats;

  ExpenseStatsModel({
    required this.startDate,
    required this.endDate,
    required this.totalExpense,
    required this.totalIncome,
    required this.netCashflow,
    required this.byCategory,
    required this.dailyStats,
  });

  factory ExpenseStatsModel.fromJson(Map<String, dynamic> json) {
    return ExpenseStatsModel(
      startDate: json['startDate'] as String? ?? '',
      endDate: json['endDate'] as String? ?? '',
      totalExpense: (json['totalExpense'] as num?)?.toInt() ?? 0,
      totalIncome: (json['totalIncome'] as num?)?.toInt() ?? 0,
      netCashflow: (json['netCashflow'] as num?)?.toInt() ?? 0,
      byCategory: (json['byCategory'] as List<dynamic>?)
              ?.map((e) => CategoryExpenseStatModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      dailyStats: (json['dailyStats'] as List<dynamic>?)
              ?.map((e) => DailyExpenseStatModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'startDate': startDate,
      'endDate': endDate,
      'totalExpense': totalExpense,
      'totalIncome': totalIncome,
      'netCashflow': netCashflow,
      'byCategory': byCategory.map((e) => e.toJson()).toList(),
      'dailyStats': dailyStats.map((e) => e.toJson()).toList(),
    };
  }
}
