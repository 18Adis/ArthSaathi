// Arth Saathi account data integration v1
import 'dart:convert';

import 'package:http/http.dart' as http;

class ChatSource {
  final String id;
  final String source;
  final String url;
  final int page;
  final String? reviewedOn;

  const ChatSource({
    required this.id,
    required this.source,
    required this.url,
    required this.page,
    this.reviewedOn,
  });

  factory ChatSource.fromJson(Map<String, dynamic> json) {
    return ChatSource(
      id: json['id'],
      source: json['source'],
      url: json['url'],
      page: json['page'],
      reviewedOn: json['reviewed_on'] as String?,
    );
  }
}

class ChatResponse {
  final String answer;
  final List<ChatSource> sources;
  final String mode;
  final String? sessionId;
  final String historyStatus;
  final String? toolAction, toolInput;

  const ChatResponse({
    required this.answer,
    required this.sources,
    required this.mode,
    this.sessionId,
    this.historyStatus = "guest",
    this.toolAction,
    this.toolInput,
  });

  factory ChatResponse.fromJson(Map<String, dynamic> json) {
    final sourceList = json['sources'] as List? ?? [];

    return ChatResponse(
      answer: json['response'],
      sources: sourceList
          .map((item) => ChatSource.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      mode: json['mode'] ?? 'unknown',
      sessionId: json['session_id'] as String?,
      historyStatus: json['history_status'] as String? ?? 'guest',
      toolAction: json['tool_action'] as String?,
      toolInput: json['tool_input'] as String?,
    );
  }
}

class ApiService {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  static Future<ChatResponse> sendMessage(
    String message,
    String language, {
    String? accessToken,
    String? sessionId,
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/v1/chat'),

          headers: {
            'Content-Type': 'application/json',
            if (accessToken != null) 'Authorization': 'Bearer $accessToken',
          },

          body: jsonEncode({
            'message': message,
            'language': language,
            if (accessToken != null && sessionId != null)
              'session_id': sessionId,
          }),
        )
        .timeout(const Duration(seconds: 90));

    if (response.statusCode == 200) {
      return ChatResponse.fromJson(jsonDecode(response.body));
    }

    if (response.statusCode == 401) throw const ChatAuthenticationException();
    throw ChatApiException(
      response.statusCode,
      retryAfter: int.tryParse(response.headers['retry-after'] ?? ''),
    );
  }
}

class ChatAuthenticationException implements Exception {
  const ChatAuthenticationException();
}

class ChatApiException implements Exception {
  const ChatApiException(this.statusCode, {this.retryAfter});
  final int statusCode;
  final int? retryAfter;
}
