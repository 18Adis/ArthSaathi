import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_service.dart';

class FraudService {
  static Future<Map<String, dynamic>> checkMessage(
    String message,
  ) async {
    final response = await http.post(
      Uri.parse('${ApiService.baseUrl}/api/v1/fraud/check'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'message': message}),
    ).timeout(const Duration(seconds: 20));

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(
        jsonDecode(response.body),
      );
    }

    throw Exception('Fraud analysis failed');
  }
}
