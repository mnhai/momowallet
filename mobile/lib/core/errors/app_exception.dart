class AppException implements Exception {
  final String code;
  final String message;
  final Map<String, dynamic>? details;

  AppException({
    required this.code,
    required this.message,
    this.details,
  });

  @override
  String toString() => 'AppException(code: $code, message: $message, details: $details)';
}

