import 'package:flutter/foundation.dart';

/// Where the app finds the Coinscope backend.
///
/// Override at build time:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.20:3000
///   flutter build apk --dart-define=API_BASE_URL=https://coinscope-api.onrender.com
class AppConfig {
  AppConfig._();

  static const String _fromEnvironment = String.fromEnvironment('API_BASE_URL');

  static String get apiBaseUrl {
    if (_fromEnvironment.isNotEmpty) return _stripSlash(_fromEnvironment);
    // The Android emulator reaches the host machine at 10.0.2.2, not localhost.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }

  static String _stripSlash(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;
}
