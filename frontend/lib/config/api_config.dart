import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  static const String baseUrlPrefsKey = 'api_base_url';
  static const String authTokenPrefsKey = 'auth_token';

  /// Returns the default local Django API base URL for the active platform.
  /// Avoids dart:io so Flutter Web builds cleanly.
  static String get defaultBaseUrl {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api';
    }
    return 'http://127.0.0.1:8000/api';
  }

  /// Normalizes user-supplied URLs by stripping trailing slashes.
  static String normalizeBaseUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return defaultBaseUrl;
    final noTrailingSlash = trimmed.replaceAll(RegExp(r'/+$'), '');
    if (noTrailingSlash.endsWith('/api')) {
      return noTrailingSlash;
    }
    return '$noTrailingSlash/api';
  }
}
