import 'package:dio/dio.dart';

class AppException implements Exception {
  final String code;
  final String message;
  final Map<String, dynamic>? details;

  AppException({
    required this.code,
    required this.message,
    this.details,
  });

  factory AppException.from(dynamic error) {
    if (error is AppException) return error;
    if (error is DioException) {
      if (error.error is AppException) {
        return error.error as AppException;
      }
      if (error.response?.data is Map<String, dynamic>) {
        final data = error.response!.data as Map<String, dynamic>;
        if (data['error'] is Map<String, dynamic>) {
          final err = data['error'] as Map<String, dynamic>;
          return AppException(
            code: err['code'] as String? ?? 'UNKNOWN_ERROR',
            message: err['message'] as String? ?? 'Lỗi từ máy chủ',
            details: err['details'] as Map<String, dynamic>?,
          );
        }
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.connectionError) {
        return AppException(
          code: 'NETWORK_ERROR',
          message: 'Không thể kết nối tới máy chủ, vui lòng kiểm tra backend và kết nối mạng.',
        );
      }
    }
    return AppException(
      code: 'UNKNOWN_ERROR',
      message: error?.toString() ?? 'Đã xảy ra lỗi không xác định',
    );
  }

  @override
  String toString() => 'AppException(code: $code, message: $message, details: $details)';
}

