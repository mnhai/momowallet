import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/expense_category.dart';
import '../models/expense_stats.dart';
import '../models/spending_limit.dart';

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return ExpenseRepository(dio);
});

class ExpenseRepository {
  final Dio _dio;

  ExpenseRepository(this._dio);

  Future<List<ExpenseCategoryModel>> getCategories() async {
    final response = await _dio.get(ApiEndpoints.expenseCategories);
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((e) => ExpenseCategoryModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<ExpenseCategoryModel> assignCategory(String transactionId, String categoryId) async {
    final response = await _dio.put(
      ApiEndpoints.transactionCategory(transactionId),
      data: {'categoryId': categoryId},
    );
    return ExpenseCategoryModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<ExpenseStatsModel> getStats({String? from, String? to}) async {
    final queryParams = <String, dynamic>{};
    if (from != null && from.isNotEmpty) queryParams['from'] = from;
    if (to != null && to.isNotEmpty) queryParams['to'] = to;

    final response = await _dio.get(
      ApiEndpoints.expenseStats,
      queryParameters: queryParams,
    );
    return ExpenseStatsModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<SpendingLimitPreviewModel> previewLimit({
    required int amount,
    required String periodType,
    String? startDate,
    String? endDate,
  }) async {
    final data = <String, dynamic>{
      'amount': amount,
      'periodType': periodType,
    };
    if (startDate != null) data['startDate'] = startDate;
    if (endDate != null) data['endDate'] = endDate;

    final response = await _dio.post(
      ApiEndpoints.expenseLimitPreview,
      data: data,
    );
    return SpendingLimitPreviewModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<SpendingLimitModel> createLimit({
    required int amount,
    required String periodType,
    String? startDate,
    String? endDate,
    bool? acknowledgeBelowSpent,
  }) async {
    final data = <String, dynamic>{
      'amount': amount,
      'periodType': periodType,
      'acknowledgeBelowSpent': acknowledgeBelowSpent ?? false,
    };
    if (startDate != null) data['startDate'] = startDate;
    if (endDate != null) data['endDate'] = endDate;

    final response = await _dio.post(
      ApiEndpoints.expenseLimits,
      data: data,
    );
    return SpendingLimitModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<List<SpendingLimitModel>> getLimits() async {
    final response = await _dio.get(ApiEndpoints.expenseLimits);
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((e) => SpendingLimitModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<SpendingLimitModel> getLimitById(String id) async {
    final response = await _dio.get(ApiEndpoints.expenseLimitDetail(id));
    return SpendingLimitModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<SpendingLimitModel> updateLimit(
    String id, {
    required int amount,
    String? endDate,
    bool? acknowledgeBelowSpent,
  }) async {
    final data = <String, dynamic>{
      'amount': amount,
      'periodType': 'MONTH', // dummy for schema validation
      'acknowledgeBelowSpent': acknowledgeBelowSpent ?? false,
    };
    if (endDate != null) data['endDate'] = endDate;

    final response = await _dio.put(
      ApiEndpoints.expenseLimitDetail(id),
      data: data,
    );
    return SpendingLimitModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<void> deleteLimit(String id) async {
    await _dio.delete(ApiEndpoints.expenseLimitDetail(id));
  }
}
