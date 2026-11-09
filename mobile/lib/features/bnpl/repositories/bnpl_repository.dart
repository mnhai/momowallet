import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/bnpl_debt_model.dart';
import '../models/bnpl_profile_model.dart';
import '../models/bnpl_quote_model.dart';
import '../models/bnpl_repayment_model.dart';
import '../models/payment_service_model.dart';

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

  Future<List<PaymentServiceModel>> getServices() async {
    final response = await _dio.get(ApiEndpoints.bnplServices);
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((e) => PaymentServiceModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<BnplDebtModel> payService({
    required String serviceCode,
    required int amount,
    Map<String, dynamic>? serviceDetails,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.bnplPay,
      data: {
        'serviceCode': serviceCode,
        'amount': amount,
        'serviceDetails': serviceDetails,
      },
    );
    return BnplDebtModel.fromJson(response.data['data'] as Map<String, dynamic>);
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
  }) async {
    final response = await _dio.post(
      ApiEndpoints.bnplRepayments,
      data: {
        'quoteId': quoteId,
        if (pin != null) 'pin': pin,
      },
    );
    return BnplRepaymentModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }
}
