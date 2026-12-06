import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/bnpl_debt_model.dart';
import '../models/bnpl_profile_model.dart';
import '../models/bnpl_quote_model.dart';
import '../models/bnpl_repayment_model.dart';

final bnplRepositoryProvider = Provider<BnplRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return BnplRepository(dio);
});

class BnplRepository {
  final Dio _dio;

  BnplRepository(this._dio);

  Future<BnplProfileModel> register({String termsVersion = '1.0'}) async {
    final response = await _dio.post(
      ApiEndpoints.bnplRegister,
      data: {'termsVersion': termsVersion},
    );
    return BnplProfileModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<BnplProfileModel> getProfile() async {
    final response = await _dio.get(ApiEndpoints.bnplProfile);
    return BnplProfileModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<List<BnplDebtModel>> getDebts() async {
    final response = await _dio.get(ApiEndpoints.bnplDebts);
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((e) => BnplDebtModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<BnplQuoteModel> createQuote({
    required String method,
    int? amount,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.bnplRepaymentsQuote,
      data: {
        'method': method,
        if (amount != null) 'amount': amount,
      },
    );
    return BnplQuoteModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<BnplRepaymentModel> executeRepayment({
    required String quoteId,
    String? pin,
    String? authToken,
    String? idempotencyKey,
  }) async {
    final headers = <String, dynamic>{};
    if (authToken != null && authToken.isNotEmpty) {
      headers['X-Auth-Token'] = authToken;
    }
    if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
      headers['Idempotency-Key'] = idempotencyKey;
    }

    final response = await _dio.post(
      ApiEndpoints.bnplRepayments,
      data: {
        'quoteId': quoteId,
        if (pin != null) 'pin': pin,
      },
      options: headers.isNotEmpty ? Options(headers: headers) : null,
    );
    return BnplRepaymentModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }
}
