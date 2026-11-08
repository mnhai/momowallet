import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../config/app_config.dart';
import '../constants/api_endpoints.dart';
import '../errors/app_exception.dart';
import '../storage/secure_storage_service.dart';

final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

final dioProvider = Provider<Dio>((ref) {
  final secureStorage = ref.watch(secureStorageProvider);

  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        // 1. Inject Bearer token if present
        final token = await secureStorage.getAccessToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }

        // 2. Inject Idempotency-Key for mutating requests (QT-GD-01.5)
        final method = options.method.toUpperCase();
        if (['POST', 'PUT', 'PATCH', 'DELETE'].contains(method)) {
          if (!options.headers.containsKey('Idempotency-Key')) {
            options.headers['Idempotency-Key'] = const Uuid().v4();
          }
        }

        return handler.next(options);
      },
      onError: (DioException error, handler) async {
        // Refresh token interceptor on 401 Unauthorized
        if (error.response?.statusCode == 401 &&
            !error.requestOptions.path.contains('/auth/login') &&
            !error.requestOptions.path.contains('/auth/register') &&
            !error.requestOptions.path.contains('/auth/token/refresh')) {
          final refreshToken = await secureStorage.getRefreshToken();
          if (refreshToken != null && refreshToken.isNotEmpty) {
            try {
              final refreshDio = Dio(
                BaseOptions(
                  baseUrl: AppConfig.apiBaseUrl,
                  headers: {'Content-Type': 'application/json'},
                ),
              );
              final res = await refreshDio.post(
                ApiEndpoints.refreshToken,
                data: {'refreshToken': refreshToken},
              );
              if (res.statusCode == 200 && res.data != null) {
                final data = res.data['data'] as Map<String, dynamic>?;
                if (data != null) {
                  final newAccess = data['accessToken'] as String?;
                  final newRefresh = data['refreshToken'] as String?;
                  if (newAccess != null && newRefresh != null) {
                    await secureStorage.saveTokens(
                      accessToken: newAccess,
                      refreshToken: newRefresh,
                    );
                    final reqOptions = error.requestOptions;
                    reqOptions.headers['Authorization'] = 'Bearer $newAccess';
                    final retryRes = await dio.fetch(reqOptions);
                    return handler.resolve(retryRes);
                  }
                }
              }
            } catch (e) {
              await secureStorage.clearAuthData();
            }
          }
        }

        if (error.response?.data is Map<String, dynamic>) {
          final data = error.response!.data as Map<String, dynamic>;
          if (data['error'] is Map<String, dynamic>) {
            final err = data['error'] as Map<String, dynamic>;
            final appException = AppException(
              code: err['code'] as String? ?? 'UNKNOWN_ERROR',
              message: err['message'] as String? ?? 'Lỗi không xác định từ máy chủ',
              details: err['details'] as Map<String, dynamic>?,
            );
            return handler.reject(
              DioException(
                requestOptions: error.requestOptions,
                response: error.response,
                type: error.type,
                error: appException,
              ),
            );
          }
        }
        return handler.next(error);
      },
    ),
  );

  return dio;
});
