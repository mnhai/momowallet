import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../config/app_config.dart';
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
      onError: (DioException error, handler) {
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
