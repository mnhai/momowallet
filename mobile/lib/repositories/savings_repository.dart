import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../models/savings_product.dart';
import '../models/tailoc_account.dart';
import '../models/tailoc_interest_record.dart';
import '../models/term_deposit.dart';

final savingsRepositoryProvider = Provider<SavingsRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return SavingsRepository(dio);
});

class SavingsRepository {
  final Dio _dio;

  SavingsRepository(this._dio);

  Future<List<SavingsProductModel>> getProducts() async {
    final response = await _dio.get(ApiEndpoints.savingsProducts);
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((e) => SavingsProductModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<TermDepositPreviewModel> previewOpenDeposit({
    required String productCode,
    required int amount,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.termDepositsPreview,
      data: {
        'productCode': productCode,
        'amount': amount,
      },
    );
    return TermDepositPreviewModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<TermDepositModel> openDeposit({
    required String productCode,
    required int amount,
    String? authToken,
  }) async {
    final headers = <String, dynamic>{};
    if (authToken != null && authToken.isNotEmpty) {
      headers['X-Auth-Token'] = authToken;
    }

    final response = await _dio.post(
      ApiEndpoints.termDeposits,
      data: {
        'productCode': productCode,
        'amount': amount,
      },
      options: Options(headers: headers),
    );
    return TermDepositModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<List<TermDepositModel>> getDeposits() async {
    final response = await _dio.get(ApiEndpoints.termDeposits);
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((e) => TermDepositModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<TermDepositModel> getDepositDetail(String id) async {
    final response = await _dio.get(ApiEndpoints.termDepositDetail(id));
    return TermDepositModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<TermDepositSettlePreviewModel> previewSettle(String id, {int? amount}) async {
    final response = await _dio.post(
      ApiEndpoints.termDepositSettlePreview(id),
      data: amount != null ? {'amount': amount} : null,
    );
    return TermDepositSettlePreviewModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<TermDepositSettleModel> settleDeposit(String id, {int? amount, String? authToken}) async {
    final headers = <String, dynamic>{};
    if (authToken != null && authToken.isNotEmpty) {
      headers['X-Auth-Token'] = authToken;
    }

    final response = await _dio.post(
      ApiEndpoints.termDepositSettle(id),
      data: amount != null ? {'amount': amount} : null,
      options: Options(headers: headers),
    );
    return TermDepositSettleModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<TailocAccountModel> getTailocOverview() async {
    final response = await _dio.get(ApiEndpoints.tailoc);
    return TailocAccountModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<TailocAccountModel> depositTailoc({required int amount, String? authToken}) async {
    final headers = <String, dynamic>{};
    if (authToken != null && authToken.isNotEmpty) {
      headers['X-Auth-Token'] = authToken;
    }

    final response = await _dio.post(
      ApiEndpoints.tailocDeposit,
      data: {'amount': amount},
      options: Options(headers: headers),
    );
    return TailocAccountModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<TailocAccountModel> withdrawTailoc({required int amount, String? authToken}) async {
    final headers = <String, dynamic>{};
    if (authToken != null && authToken.isNotEmpty) {
      headers['X-Auth-Token'] = authToken;
    }

    final response = await _dio.post(
      ApiEndpoints.tailocWithdraw,
      data: {'amount': amount},
      options: Options(headers: headers),
    );
    return TailocAccountModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<List<TailocInterestRecordModel>> getTailocInterestHistory() async {
    final response = await _dio.get(ApiEndpoints.tailocInterestHistory);
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((e) => TailocInterestRecordModel.fromJson(e as Map<String, dynamic>)).toList();
  }
}
