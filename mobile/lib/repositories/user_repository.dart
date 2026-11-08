import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../models/user.dart';

final userRepositoryProvider = Provider<UserRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return UserRepository(dio);
});

class UserRepository {
  final Dio _dio;

  UserRepository(this._dio);

  Future<UserModel> getProfile() async {
    final response = await _dio.get(ApiEndpoints.me);
    return UserModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<UserModel> updateProfile({
    String? fullName,
    String? phone,
    String? email,
  }) async {
    final response = await _dio.patch(
      ApiEndpoints.me,
      data: {
        if (fullName != null) 'fullName': fullName,
        if (phone != null) 'phone': phone,
        if (email != null) 'email': email,
      },
    );
    return UserModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<void> setPin(String pin) async {
    await _dio.put(
      ApiEndpoints.securityPin,
      data: {'pin': pin},
    );
  }

  Future<UserModel> updateSettings({
    bool? biometricLoginEnabled,
    bool? pushEnabled,
  }) async {
    final response = await _dio.put(
      '${ApiEndpoints.me}/settings',
      data: {
        if (biometricLoginEnabled != null) 'biometricLoginEnabled': biometricLoginEnabled,
        if (pushEnabled != null) 'pushEnabled': pushEnabled,
      },
    );
    return UserModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }
}
