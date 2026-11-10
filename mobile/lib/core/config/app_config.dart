import 'package:flutter/foundation.dart';

class AppConfig {
  static const String appName = 'Ví Điện Tử';

  static String get apiBaseUrl {
    const fromEnv = String.fromEnvironment('API_BASE_URL');
    if (fromEnv.isNotEmpty) return fromEnv;
    // Khi chạy trên Web (Chrome) hoặc desktop máy tính (Windows, macOS, Linux), gọi localhost
    if (kIsWeb ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux) {
      return 'http://localhost:8080/api/v1';
    }
    // Khi chạy trên Android Emulator, 10.0.2.2 trỏ về localhost máy host
    return 'http://10.0.2.2:8080/api/v1';
  }

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);
}
