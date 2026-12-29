import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import 'api_service.dart';
import 'auth_service.dart';

export 'money_values.dart';

const maxExpensePaise = 100000000;

/// Parse decimal rupees without rounding or binary floating-point arithmetic.
int? parseExpensePaise(String raw) {
  final match = RegExp(r'^([0-9]{1,7})(?:\.([0-9]{1,2}))?$')
      .firstMatch(raw.trim());
  if (match == null) return null;
  final value =
      int.parse(match.group(1)!) * 100 +
      int.parse((match.group(2) ?? '').padRight(2, '0'));
  return value > 0 && value <= maxExpensePaise ? value : null;
}

DateTime indiaToday() {
  final ist = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
  return DateTime(ist.year, ist.month, ist.day);
}

String dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
String monthKey(DateTime date) => dateKey(date).substring(0, 7);

String expenseUuid() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

class ExpenseEntry {
  const ExpenseEntry({
    required this.id,
    required this.amountPaise,
    required this.category,
    required this.spentOn,
    required this.note,
  });
  final String id, category, note;
  final int amountPaise;
  final DateTime spentOn;
  factory ExpenseEntry.fromJson(Map<String, dynamic> json) => ExpenseEntry(
    id: json['id'] as String,
    amountPaise: json['amount_paise'] as int,
    category: json['category'] as String,
    spentOn: DateTime.parse(json['spent_on'] as String),
    note: json['note'] as String,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'amount_paise': amountPaise,
    'category': category,
    'spent_on': dateKey(spentOn),
    'note': note,
  };
}

class MoneyDashboard {
  MoneyDashboard.fromJson(Map<String, dynamic> json)
    : total = json['total_paise'] as int,
      previousTotal = json['previous_total_paise'] as int,
      days = List<int>.from(json['daily_paise'] as List),
      categories = {
        for (final row in (json['categories'] as List))
          row['category'] as String: row['amount_paise'] as int,
      },
      expenses = (json['expenses'] as List)
          .map(
            (row) =>
                ExpenseEntry.fromJson(Map<String, dynamic>.from(row as Map)),
          )
          .toList(),
      count = json['count'] as int,
      offset = json['offset'] as int,
      limit = json['limit'] as int;
  final int total, previousTotal, count, offset, limit;
  final List<int> days;
  final Map<String, int> categories;
  final List<ExpenseEntry> expenses;
}

class SavingsGoal {
  const SavingsGoal({
    required this.id,
    required this.name,
    required this.targetPaise,
    required this.savedPaise,
    required this.version,
  });
  final String id, name;
  final int targetPaise, savedPaise, version;
  factory SavingsGoal.fromJson(Map<String, dynamic> json) => SavingsGoal(
    id: json['id'] as String,
    name: json['name'] as String,
    targetPaise: json['target_paise'] as int,
    savedPaise: json['saved_paise'] as int,
    version: json['version'] as int,
  );
  Map<String, dynamic> createJson() => {
    'id': id,
    'name': name,
    'target_paise': targetPaise,
    'saved_paise': savedPaise,
  };
}

class MoneyRequestException implements Exception {
  const MoneyRequestException(this.status);
  final int status;
}

class MoneyService {
  MoneyService(this.token);
  final String token;

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? data,
  }) async {
    if (AuthService.accessToken != token) throw StateError('Session changed');
    final request = http.Request(
      method,
      Uri.parse('${ApiService.baseUrl}/api/v1/money/$path'),
    );
    request.headers['Authorization'] = 'Bearer $token';
    if (data != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(data);
    }
    final response = await (() async {
      return http.Response.fromStream(await request.send());
    })().timeout(const Duration(seconds: 20));
    if (response.statusCode == 401 &&
        AuthService.session.value?.accessToken == token) {
      AuthService.signOut();
    }
    if (AuthService.accessToken != token ||
        response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw MoneyRequestException(response.statusCode);
    }
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  Future<MoneyDashboard> dashboard(DateTime month, {int offset = 0}) async =>
      MoneyDashboard.fromJson(
        await _request(
          'GET',
          'dashboard?month=${monthKey(month)}&offset=$offset',
        ),
      );
  Future<void> create(ExpenseEntry entry) async {
    await _request('POST', 'expenses', data: entry.toJson());
  }

  Future<void> remove(String id) async {
    await _request('DELETE', 'expenses/${Uri.encodeComponent(id)}');
  }

  Future<List<SavingsGoal>> goals() async {
    final result = await _request('GET', 'goals');
    return (result['goals'] as List)
        .map(
          (row) => SavingsGoal.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList();
  }

  Future<void> createGoal(SavingsGoal goal) async {
    await _request('POST', 'goals', data: goal.createJson());
  }

  Future<void> updateGoal(SavingsGoal goal, int saved) async {
    await _request(
      'PATCH',
      'goals/${Uri.encodeComponent(goal.id)}',
      data: {'expected_version': goal.version, 'saved_paise': saved},
    );
  }

  Future<void> deleteGoal(String id) async {
    await _request('DELETE', 'goals/${Uri.encodeComponent(id)}');
  }
}
