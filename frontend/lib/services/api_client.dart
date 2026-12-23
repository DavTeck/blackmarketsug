import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiClient {
  String _baseUrl;
  String? _token;
  final http.Client _httpClient;

  static const Duration _timeout = Duration(seconds: 15);

  ApiClient({
    String? baseUrl,
    this._token,
    http.Client? httpClient,
  })  : _baseUrl = ApiConfig.normalizeBaseUrl(
          baseUrl ?? ApiConfig.defaultBaseUrl,
        ),
        _httpClient = httpClient ?? http.Client();

  String get baseUrl => _baseUrl;
  String? get token => _token;

  void updateBaseUrl(String newBaseUrl) {
    _baseUrl = ApiConfig.normalizeBaseUrl(newBaseUrl);
  }

  void updateToken(String? newToken) {
    _token = (newToken != null && newToken.trim().isNotEmpty)
        ? newToken.trim()
        : null;
  }

  Map<String, String> _headers({bool includeJson = true}) {
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (includeJson) {
      headers['Content-Type'] = 'application/json';
    }
    if (_token != null) {
      headers['Authorization'] = 'Token $_token';
    }
    return headers;
  }

  Uri _buildUri(String path, [Map<String, String>? queryParams]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$_baseUrl$cleanPath');
    if (queryParams == null || queryParams.isEmpty) return uri;
    final filtered = Map<String, String>.fromEntries(
      queryParams.entries.where((e) => e.value.trim().isNotEmpty),
    );
    return uri.replace(queryParameters: filtered.isEmpty ? null : filtered);
  }

  Future<dynamic> get(
    String path, {
    Map<String, String>? queryParams,
  }) async {
    return _send(
      () => _httpClient.get(
        _buildUri(path, queryParams),
        headers: _headers(includeJson: false),
      ),
    );
  }

  Future<dynamic> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    return _send(
      () => _httpClient.post(
        _buildUri(path),
        headers: _headers(),
        body: jsonEncode(body ?? const {}),
      ),
    );
  }

  Future<dynamic> patch(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    return _send(
      () => _httpClient.patch(
        _buildUri(path),
        headers: _headers(),
        body: jsonEncode(body ?? const {}),
      ),
    );
  }

  Future<dynamic> delete(String path) async {
    return _send(
      () => _httpClient.delete(
        _buildUri(path),
        headers: _headers(includeJson: false),
      ),
    );
  }

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    try {
      final response = await request().timeout(_timeout);
      return _decodeResponse(response);
    } on TimeoutException {
      throw const ApiException(
        'Request timed out. Check that the Django server is running.',
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
        'Could not reach the server at $_baseUrl. Ensure Django is running.',
      );
    }
  }

  dynamic _decodeResponse(http.Response response) {
    final hasBody = response.body.trim().isNotEmpty;
    dynamic decoded;
    if (hasBody) {
      try {
        decoded = jsonDecode(response.body);
      } catch (_) {
        decoded = response.body;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    throw ApiException(
      _extractErrorMessage(decoded, response.statusCode),
      statusCode: response.statusCode,
    );
  }

  String _extractErrorMessage(dynamic data, int statusCode) {
    if (data is Map) {
      if (data['detail'] != null) {
        return data['detail'].toString();
      }
      if (data['error'] != null) {
        return data['error'].toString();
      }
      final messages = <String>[];
      for (final entry in data.entries) {
        final key = entry.key.toString();
        final value = entry.value;
        final text = value is List
            ? value.map((e) => e.toString()).join(' ')
            : value.toString();
        if (key == 'non_field_errors') {
          messages.add(text);
        } else {
          messages.add('${key.replaceAll('_', ' ')}: $text');
        }
      }
      if (messages.isNotEmpty) {
        return messages.join('\n');
      }
    } else if (data is List && data.isNotEmpty) {
      return data.map((e) => e.toString()).join(' ');
    }
    return 'Request failed (HTTP $statusCode).';
  }
}
