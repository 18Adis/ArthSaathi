import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api_service.dart';

enum AuthFailure { credentials, registration, network, request }

class AuthException implements Exception {
  final AuthFailure failure;
  const AuthException(this.failure);
}

class AccountProfile {
  final String id;
  final String name;
  final String email;

  const AccountProfile({required this.id, required this.name, required this.email});

  factory AccountProfile.fromJson(Map<String, dynamic> json) => AccountProfile(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
  );
}

class AuthSession {
  final AccountProfile profile;
  final String accessToken;
  final DateTime expiresAt;

  const AuthSession({required this.profile, required this.accessToken, required this.expiresAt});
}

class AuthService {
  AuthService._();

  static final ValueNotifier<AuthSession?> _session = ValueNotifier(null);
  static ValueListenable<AuthSession?> get session => _session;
  static Timer? _expiryTimer;
  static const _timeout = Duration(seconds: 20);

  // Used by future authenticated API services. Never persist or print this token.
  static String? get accessToken {
    final current = _session.value;
    if (current == null || !DateTime.now().isBefore(current.expiresAt)) {
      if (current != null) signOut();
      return null;
    }
    return current.accessToken;
  }

  static Uri _uri(String path) => Uri.parse('${ApiService.baseUrl}/api/v1/auth/$path');

  static Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(_timeout);
    } on TimeoutException {
      throw const AuthException(AuthFailure.network);
    } on http.ClientException {
      throw const AuthException(AuthFailure.network);
    } catch (_) {
      throw const AuthException(AuthFailure.request);
    }
  }

  static Map<String, dynamic> _object(http.Response response) {
    try {
      return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
    } catch (_) {
      throw const AuthException(AuthFailure.request);
    }
  }

  static Future<void> register({required String name, required String email, required String password}) async {
    final response = await _send(() => http.post(
      _uri('register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'name': name, 'email': email, 'password': password}),
    ));
    if (response.statusCode == 201) return;
    if (response.statusCode == 400 || response.statusCode == 409 || response.statusCode == 422) {
      throw const AuthException(AuthFailure.registration);
    }
    throw const AuthException(AuthFailure.request);
  }

  static Future<void> signIn({required String email, required String password}) async {
    final requestedAt = DateTime.now();
    final response = await _send(() => http.post(
      _uri('login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    ));
    if (response.statusCode == 401 || response.statusCode == 422) {
      throw const AuthException(AuthFailure.credentials);
    }
    if (response.statusCode != 200) throw const AuthException(AuthFailure.request);

    final data = _object(response);
    final token = data['access_token'];
    final expires = data['expires_in'];
    if (token is! String || token.isEmpty || expires is! int || expires <= 0) {
      throw const AuthException(AuthFailure.request);
    }

    final profileResponse = await _send(() => http.get(
      _uri('me'), headers: {'Authorization': 'Bearer $token'},
    ));
    if (profileResponse.statusCode != 200) throw const AuthException(AuthFailure.request);
    final profile = AccountProfile.fromJson(_object(profileResponse));
    final expiresAt = requestedAt.add(Duration(seconds: expires));
    final remaining = expiresAt.difference(DateTime.now());
    if (remaining <= Duration.zero) throw const AuthException(AuthFailure.request);
    _expiryTimer?.cancel();
    _session.value = AuthSession(profile: profile, accessToken: token, expiresAt: expiresAt);
    _expiryTimer = Timer(remaining, signOut);
  }

  static void signOut() {
    _expiryTimer?.cancel();
    _expiryTimer = null;
    _session.value = null;
  }
}
