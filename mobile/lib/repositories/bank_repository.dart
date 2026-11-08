import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../models/bank.dart';
import '../models/bank_link.dart';
import '../models/bank_link_verify_response.dart';
import '../models/unlink_check_response.dart';

final bankRepositoryProvider = Provider<BankRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return BankRepository(dio);
});

class BankRepository {
  final Dio _dio;

  BankRepository(this._dio);

  Future<List<BankModel>> getSupportedBanks() async {
    final response = await _dio.get(ApiEndpoints.banks);
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((e) => BankModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<BankLinkModel>> getBankLinks() async {
    final response = await _dio.get(ApiEndpoints.bankLinks);
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((e) => BankLinkModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<BankLinkVerifyResponse> verifyBankLink({
    required String bankCode,
    required String accountNumber,
    required String accountHolderName,
  }) async {
    final response = await _dio.post(
      '${ApiEndpoints.bankLinks}/verify',
      data: {
        'bankCode': bankCode,
        'accountNumber': accountNumber,
        'accountHolderName': accountHolderName,
      },
    );
    return BankLinkVerifyResponse.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<BankLinkModel> linkBank({
    required String verificationId,
    required String authToken,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.bankLinks,
      data: {
        'verificationId': verificationId,
      },
      options: Options(
        headers: {
          'X-Auth-Token': authToken,
        },
      ),
    );
    return BankLinkModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<UnlinkCheckResponse> checkCanUnlink(String bankLinkId) async {
    final response = await _dio.post(
      '${ApiEndpoints.bankLinks}/$bankLinkId/unlink/check',
    );
    return UnlinkCheckResponse.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<BankLinkModel> unlinkBank({
    required String bankLinkId,
    required String authToken,
  }) async {
    final response = await _dio.post(
      '${ApiEndpoints.bankLinks}/$bankLinkId/unlink',
      options: Options(
        headers: {
          'X-Auth-Token': authToken,
        },
      ),
    );
    return BankLinkModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }
}
