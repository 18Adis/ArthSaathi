import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_service.dart';
import 'auth_service.dart';

class AccountDataService {
  static const _timeout = Duration(seconds: 20);

  static Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? data,
  }) async {
    final token = AuthService.accessToken;
    if (token == null) throw const AuthException(AuthFailure.credentials);
    final uri = Uri.parse('${ApiService.baseUrl}/api/v1/account/$path');
    final request = http.Request(method, uri);
    request.headers['Authorization'] = 'Bearer $token';
    if (data != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(data);
    }
    final response = await (() async {
      final streamed = await request.send();
      return http.Response.fromStream(streamed);
    })().timeout(_timeout);
    if (response.statusCode == 401) {
      if (AuthService.session.value?.accessToken == token)
        AuthService.signOut();
      throw const AuthException(AuthFailure.credentials);
    }
    if (response.statusCode != 200)
      throw const AuthException(AuthFailure.request);
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  static Future<Map<String, dynamic>> preferences() =>
      _request('GET', 'preferences');
  static Future<Map<String, dynamic>> updatePreferences(
    Map<String, dynamic> values,
  ) => _request('PATCH', 'preferences', data: values);
  static Future<Map<String, dynamic>> progress() => _request('GET', 'progress');
  static Future<List<Map<String, dynamic>>> history({int offset = 0}) async {
    final result = await _request('GET', 'history?limit=30&offset=$offset');
    return (result['sessions'] as List)
        .map((row) => Map<String, dynamic>.from(row))
        .toList();
  }

  static Future<List<Map<String, dynamic>>> messages(
    String sessionId, {
    int offset = 0,
  }) async {
    final result = await _request(
      'GET',
      'history/${Uri.encodeComponent(sessionId)}?limit=100&offset=$offset',
    );
    return (result['messages'] as List)
        .map((row) => Map<String, dynamic>.from(row))
        .toList();
  }

  static Future<void> clearHistory() async {
    await _request('DELETE', 'history');
  }

  static Future<Map<String, dynamic>> personalization() =>
      _request('GET', 'personalization');
  static Future<Map<String, dynamic>> savePersonalization(
    String lifeStage,
    String focus,
  ) => _request(
    'PATCH',
    'personalization',
    data: {'life_stage': lifeStage, 'focus': focus},
  );
  static Future<Map<String, dynamic>> clearPersonalization() =>
      _request('DELETE', 'personalization');
}
