import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../models/user.dart';
import '../services/api_client.dart';

class AuthProvider extends ChangeNotifier {
  final ApiClient apiClient;

  AppUser? _user;
  bool _initialized = false;
  bool _loading = false;
  String? _error;

  AuthProvider({required this.apiClient});

  AppUser? get user => _user;
  bool get isAuthenticated => _user != null && apiClient.token != null;
  bool get initialized => _initialized;
  bool get loading => _loading;
  String? get error => _error;
  String get baseUrl => apiClient.baseUrl;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(ApiConfig.baseUrlPrefsKey);
    if (savedUrl != null && savedUrl.trim().isNotEmpty) {
      apiClient.updateBaseUrl(savedUrl);
    }

    final savedToken = prefs.getString(ApiConfig.authTokenPrefsKey);
    if (savedToken != null && savedToken.trim().isNotEmpty) {
      apiClient.updateToken(savedToken);
      try {
        await refreshProfile(silent: true);
      } on ApiException catch (e) {
        if (e.statusCode == 401 || e.statusCode == 403) {
          await _clearSession();
        }
      } catch (_) {
        // Keep token stored so the user can retry once the server is online.
      }
    }

    _initialized = true;
    notifyListeners();
  }

  Future<bool> login({
    required String username,
    required String password,
  }) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await apiClient.post(
        '/auth/login/',
        body: {
          'username': username.trim(),
          'password': password,
        },
      ) as Map<String, dynamic>;

      await _persistAuthResponse(data);
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String username,
    required String email,
    required String password,
    String firstName = '',
    String lastName = '',
  }) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await apiClient.post(
        '/auth/register/',
        body: {
          'username': username.trim(),
          'email': email.trim(),
          'password': password,
          'first_name': firstName.trim(),
          'last_name': lastName.trim(),
        },
      ) as Map<String, dynamic>;

      await _persistAuthResponse(data);
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> refreshProfile({bool silent = false}) async {
    if (apiClient.token == null) return;
    try {
      final data = await apiClient.get('/auth/me/') as Map<String, dynamic>;
      _user = AppUser.fromJson(data);
      _error = null;
      if (!silent) notifyListeners();
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await _clearSession();
      }
      if (!silent) rethrow;
    }
  }

  Future<void> logout() async {
    _loading = true;
    notifyListeners();
    try {
      if (apiClient.token != null) {
        await apiClient.post('/auth/logout/');
      }
    } catch (_) {
      // Clear local session even if server is unreachable.
    } finally {
      await _clearSession();
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> setBaseUrl(String rawUrl) async {
    final normalized = ApiConfig.normalizeBaseUrl(rawUrl);
    apiClient.updateBaseUrl(normalized);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(ApiConfig.baseUrlPrefsKey, normalized);
    notifyListeners();
  }

  Future<void> resetBaseUrl() async {
    apiClient.updateBaseUrl(ApiConfig.defaultBaseUrl);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(ApiConfig.baseUrlPrefsKey);
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Future<void> _persistAuthResponse(Map<String, dynamic> data) async {
    final token = (data['token'] ?? '').toString();
    final userJson = data['user'] as Map<String, dynamic>;
    apiClient.updateToken(token);
    _user = AppUser.fromJson(userJson);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(ApiConfig.authTokenPrefsKey, token);
  }

  Future<void> _clearSession() async {
    apiClient.updateToken(null);
    _user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(ApiConfig.authTokenPrefsKey);
  }
}
