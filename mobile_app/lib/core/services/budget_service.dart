import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_service.dart';

class BudgetService {
  static Future<Map<String, dynamic>> calculateBudget(
    Map<String, dynamic> data,
  ) async {
    final response = await http.post(
      Uri.parse('${ApiService.baseUrl}/api/v1/budget/plan'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    ).timeout(const Duration(seconds: 20));

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(
        jsonDecode(response.body),
      );
    }

    throw Exception('Budget calculation failed');
  }
}
