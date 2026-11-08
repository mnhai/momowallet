import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../models/auth_challenge.dart';
import '../models/auth_tokens.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return AuthRepository(dio);
});

class AuthRepository {
  final Dio _dio;

  AuthRepository(this._dio);

  Future<Map<String, dynamic>> registerStart({
    required String phone,
    required String fullName,
    required String password,
    String? email,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.registerStart,
      data: {
        'phone': phone,
        'fullName': fullName,
        'password': password,
        if (email != null && email.isNotEmpty) 'email': email,
      },
    );
    return response.data['data'] as Map<String, dynamic>;
  }

  Future<AuthTokens> registerComplete({
    required String registrationId,
    required String authToken,
    required String deviceId,
    String platform = 'MOBILE',
    String? model,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.registerComplete,
      options: Options(
        headers: {
          'X-Auth-Token': authToken,
        },
      ),
      data: {
        'registrationId': registrationId,
        'deviceId': deviceId,
        'platform': platform,
        if (model != null) 'model': model,
      },
    );
    return AuthTokens.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<AuthTokens> login({
    required String phone,
    required String password,
    String? deviceId,
    String platform = 'MOBILE',
    String? model,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.login,
      data: {
        'phone': phone,
        'password': password,
        if (deviceId != null) 'deviceId': deviceId,
        'platform': platform,
        if (model != null) 'model': model,
      },
    );
    return AuthTokens.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<AuthTokens> refreshToken(String refreshToken) async {
    final response = await _dio.post(
      ApiEndpoints.refreshToken,
      data: {
        'refreshToken': refreshToken,
      },
    );
    return AuthTokens.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<void> logout(String? refreshToken) async {
    await _dio.post(
      ApiEndpoints.logout,
      data: {
        if (refreshToken != null) 'refreshToken': refreshToken,
      },
    );
  }

  Future<AuthChallengeModel> forgotPassword(String phone) async {
    final response = await _dio.post(
      ApiEndpoints.forgotPassword,
      data: {'phone': phone},
    );
    return AuthChallengeModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<void> resetPassword({
    required String phone,
    required String newPassword,
    required String authToken,
  }) async {
    await _dio.post(
      ApiEndpoints.resetPassword,
      options: Options(
        headers: {
          'X-Auth-Token': authToken,
        },
      ),
      data: {
        'phone': phone,
        'newPassword': newPassword,
      },
    );
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    String? deviceId,
  }) async {
    await _dio.post(
      ApiEndpoints.changePassword,
      options: Options(
        headers: {
          if (deviceId != null) 'X-Device-Id': deviceId,
        },
      ),
      data: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
  }
}
