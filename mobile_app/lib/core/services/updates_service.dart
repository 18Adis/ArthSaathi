import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_service.dart';

class UpdatesService {
  static Future<Map<String, dynamic>> fetch() async {
    final res = await http
        .get(Uri.parse('${ApiService.baseUrl}/api/v1/updates'))
        .timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) throw StateError('Updates unavailable');
    return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
  }
}
