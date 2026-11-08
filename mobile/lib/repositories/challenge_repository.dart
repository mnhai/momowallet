import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../models/auth_challenge.dart';

final challengeRepositoryProvider = Provider<ChallengeRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return ChallengeRepository(dio);
});

class ChallengeRepository {
  final Dio _dio;

  ChallengeRepository(this._dio);

  Future<AuthChallengeModel> createChallenge({
    String? userId,
    required String subjectType,
    required String subjectId,
    required String purpose,
    String allowedMethods = 'OTP',
    String? bindingHash,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.challenges,
      data: {
        if (userId != null) 'userId': userId,
        'subjectType': subjectType,
        'subjectId': subjectId,
        'purpose': purpose,
        'allowedMethods': allowedMethods,
        if (bindingHash != null) 'bindingHash': bindingHash,
      },
    );
    return AuthChallengeModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<AuthChallengeModel> verifyChallenge({
    required String challengeId,
    required String method,
    required String code,
    String? bindingHash,
  }) async {
    final response = await _dio.post(
      '${ApiEndpoints.challenges}/$challengeId/verify',
      data: {
        'method': method,
        'code': code,
        if (bindingHash != null) 'bindingHash': bindingHash,
      },
    );
    return AuthChallengeModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<void> resendOtp(String challengeId) async {
    await _dio.post('${ApiEndpoints.challenges}/$challengeId/otp/resend');
  }
}
