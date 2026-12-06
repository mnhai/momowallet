import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../models/preview_response.dart';
import '../models/recipient.dart';
import '../models/transaction.dart';

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return TransactionRepository(dio);
});

class TransactionRepository {
  final Dio _dio;

  TransactionRepository(this._dio);

  Future<RecipientModel> lookupRecipient(String phone) async {
    final response = await _dio.get(
      ApiEndpoints.recipientLookup,
      queryParameters: {'phone': phone},
    );
    return RecipientModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<PreviewResponseModel> previewTransfer({
    required String recipientPhone,
    required int amount,
    String fundingSource = 'MAIN_WALLET',
  }) async {
    final response = await _dio.post(
      ApiEndpoints.transferPreview,
      data: {
        'recipientPhone': recipientPhone,
        'amount': amount,
        'fundingSource': fundingSource,
      },
    );
    return PreviewResponseModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<TransactionModel> transfer({
    required String recipientPhone,
    required int amount,
    String? note,
    required String authToken,
    String? idempotencyKey,
    String fundingSource = 'MAIN_WALLET',
  }) async {
    final headers = <String, dynamic>{
      'X-Auth-Token': authToken,
    };
    if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
      headers['Idempotency-Key'] = idempotencyKey;
    }

    final response = await _dio.post(
      ApiEndpoints.transfers,
      data: {
        'recipientPhone': recipientPhone,
        'amount': amount,
        'note': note,
        'fundingSource': fundingSource,
      },
      options: Options(headers: headers),
    );
    return TransactionModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<PreviewResponseModel> previewTopup({
    required String bankLinkId,
    required int amount,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.topupPreview,
      data: {
        'bankLinkId': bankLinkId,
        'amount': amount,
      },
    );
    return PreviewResponseModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<TransactionModel> topup({
    required String bankLinkId,
    required int amount,
    required String authToken,
    String? idempotencyKey,
  }) async {
    final headers = <String, dynamic>{
      'X-Auth-Token': authToken,
    };
    if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
      headers['Idempotency-Key'] = idempotencyKey;
    }

    final response = await _dio.post(
      ApiEndpoints.topups,
      data: {
        'bankLinkId': bankLinkId,
        'amount': amount,
      },
      options: Options(headers: headers),
    );
    return TransactionModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<PreviewResponseModel> previewWithdrawal({
    required String bankLinkId,
    required int amount,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.withdrawalPreview,
      data: {
        'bankLinkId': bankLinkId,
        'amount': amount,
      },
    );
    return PreviewResponseModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<TransactionModel> withdraw({
    required String bankLinkId,
    required int amount,
    required String authToken,
    String? idempotencyKey,
  }) async {
    final headers = <String, dynamic>{
      'X-Auth-Token': authToken,
    };
    if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
      headers['Idempotency-Key'] = idempotencyKey;
    }

    final response = await _dio.post(
      ApiEndpoints.withdrawals,
      data: {
        'bankLinkId': bankLinkId,
        'amount': amount,
      },
      options: Options(headers: headers),
    );
    return TransactionModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<TransactionModel> getTransactionByCode(String code) async {
    final response = await _dio.get('${ApiEndpoints.transactions}/$code');
    return TransactionModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<List<TransactionModel>> getTransactions({int page = 0, int size = 20}) async {
    final response = await _dio.get(
      ApiEndpoints.transactions,
      queryParameters: {'page': page, 'size': size},
    );
    final data = response.data['data'];
    if (data is List) {
      return data.map((e) => TransactionModel.fromJson(e as Map<String, dynamic>)).toList();
    } else if (data is Map && data['items'] is List) {
      return (data['items'] as List)
          .map((e) => TransactionModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return [];
  }
}
