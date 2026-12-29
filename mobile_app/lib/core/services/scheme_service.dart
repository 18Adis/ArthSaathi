import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_service.dart';

class SchemeService {
  static Future<Map<String, dynamic>> matchSchemes(
    Map<String, dynamic> profile,
  ) async {
    final response = await http.post(
      Uri.parse('${ApiService.baseUrl}/api/v1/schemes/match'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(profile),
    ).timeout(const Duration(seconds: 20));

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(
        jsonDecode(response.body),
      );
    }

    throw Exception('Unable to retrieve schemes.');
  }
}
