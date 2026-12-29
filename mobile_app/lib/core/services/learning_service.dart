// Arth Saathi account data integration v1
import 'auth_service.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

import 'api_service.dart';

class LearningService {
  static Future<Map<String, dynamic>> getTodayLesson() async {
    final response = await http.get(
      Uri.parse('${ApiService.baseUrl}/api/v1/learning/today'),
    ).timeout(const Duration(seconds: 20));

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(
        jsonDecode(response.body),
      );
    }

    throw Exception('Unable to load lesson');
  }

  static Future<List<Map<String, dynamic>>> getAllLessons() async {
    final response = await http.get(
      Uri.parse('${ApiService.baseUrl}/api/v1/learning/lessons'),
    ).timeout(const Duration(seconds: 20));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      return (data['lessons'] as List)
          .map((lesson) => Map<String, dynamic>.from(lesson))
          .toList();
    }

    throw Exception('Unable to load lessons');
  }

  static Future<Map<String, dynamic>> submitQuiz(
    String lessonId,
    int answerIndex,
  ) async {
    final token = AuthService.accessToken;
    final response = await http.post(
      Uri.parse(
        '${ApiService.baseUrl}/api/v1/learning/lessons/$lessonId/quiz',
      ),
      headers: {'Content-Type': 'application/json', if (token != null) 'Authorization': 'Bearer $token'},
      body: jsonEncode({
        'answer_index': answerIndex,
      }),
    ).timeout(const Duration(seconds: 20));

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(
        jsonDecode(response.body),
      );
    }

    if (response.statusCode == 401 && AuthService.session.value?.accessToken == token) {
      AuthService.signOut();
      throw const AuthException(AuthFailure.credentials);
    }
    throw Exception('Unable to evaluate answer');
  }
}
