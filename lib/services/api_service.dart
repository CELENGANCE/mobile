import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class LoginResult {
  final String name;
  final bool onboardingCompleted;

  const LoginResult({required this.name, required this.onboardingCompleted});
}

class ApiService {
  static const String _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
  );
  static String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty) return _configuredBaseUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:4000/api';
    }
    return 'http://localhost:4000/api';
  }

  static const String tokenKey = 'celengance_token';

  static int _parseMoney(dynamic value) =>
      num.tryParse(value?.toString() ?? '')?.round() ?? 0;

  static Future<String?> readToken() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(tokenKey);
  }

  static Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final token = preferences.getString(tokenKey);
    final headers = {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    final uri = Uri.parse('$baseUrl$path');
    final response = switch (method) {
      'GET' => await http.get(uri, headers: headers),
      'POST' => await http.post(
        uri,
        headers: headers,
        body: jsonEncode(body ?? {}),
      ),
      'PUT' => await http.put(
        uri,
        headers: headers,
        body: jsonEncode(body ?? {}),
      ),
      _ => throw Exception('Unsupported HTTP method'),
    };
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(data['message'] ?? 'Request failed');
    }
    return data;
  }

  static Future<LoginResult> login(String email, String password) async {
    final response = await _request(
      'POST',
      '/auth/login',
      body: {'email': email, 'password': password},
    );
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(tokenKey, response['token'] as String);
    final user = response['data'] as Map<String, dynamic>;
    return LoginResult(
      name: user['name'] as String? ?? '',
      onboardingCompleted: user['onboarding_completed'] as bool? ?? true,
    );
  }

  static Future<LoginResult> register({
    required String name,
    required String email,
    required String password,
  }) async {
    await _request(
      'POST',
      '/auth/register',
      body: {'name': name, 'email': email, 'password': password},
    );
    return login(email, password);
  }

  static Future<List<Map<String, dynamic>>> getCategories({
    required String type,
  }) async {
    final response = await _request('GET', '/categories?type=$type');
    final data = response['data'];
    if (data is! List) return const [];
    return data.map<Map<String, dynamic>>((item) {
      return Map<String, dynamic>.from(item as Map);
    }).toList();
  }

  static Future<int> resolveCategoryId({
    required String type,
    required String categoryName,
  }) async {
    final categories = await getCategories(type: type);
    final normalized = categoryName.trim().toLowerCase();
    for (final category in categories) {
      final matchName = (category['name'] as String? ?? '').toLowerCase();
      if (matchName == normalized ||
          matchName.contains(normalized) ||
          normalized.contains(matchName)) {
        return int.parse(category['id'].toString());
      }
    }

    final fallback = type == 'income' ? 'Salary' : 'Bills';
    for (final category in categories) {
      if ((category['name'] as String? ?? '').toLowerCase() ==
          fallback.toLowerCase()) {
        return int.parse(category['id'].toString());
      }
    }

    if (categories.isNotEmpty) {
      return int.parse(categories.first['id'].toString());
    }

    throw Exception('No category available for $type transactions');
  }

  static Future<void> createTransaction({
    required String name,
    required int amount,
    required String category,
    required String type,
  }) async {
    final normalizedType = type == 'income' ? 'income' : 'expense';
    final categoryId = await resolveCategoryId(
      type: normalizedType,
      categoryName: category,
    );

    await _request(
      'POST',
      '/transactions',
      body: {
        'category_id': categoryId,
        'type': normalizedType,
        'amount': amount,
        'description': name,
        'transaction_date': DateTime.now().toIso8601String(),
      },
    );
  }

  static Future<void> updateTransaction({
    required int id,
    required String name,
    required int amount,
    required String category,
    required String type,
  }) async {
    final normalizedType = type == 'income' ? 'income' : 'expense';
    final categoryId = await resolveCategoryId(
      type: normalizedType,
      categoryName: category,
    );

    await _request(
      'PUT',
      '/transactions/$id',
      body: {
        'category_id': categoryId,
        'type': normalizedType,
        'amount': amount,
        'description': name,
        'transaction_date': DateTime.now().toIso8601String(),
      },
    );
  }

  static Future<void> deleteTransaction({required int id}) async {
    await _request('DELETE', '/transactions/$id');
  }

  static Future<List<Map<String, dynamic>>> getTransactions() async {
    final response = await _request('GET', '/transactions');
    final data = response['data'];
    if (data is! List) return const [];
    return data.map<Map<String, dynamic>>((item) {
      return Map<String, dynamic>.from(item as Map);
    }).toList();
  }

  static Future<List<Map<String, dynamic>>> getGoals() async {
    final response = await _request('GET', '/goals');
    final data = response['data'];
    if (data is! List) return const [];
    return data.map<Map<String, dynamic>>((item) {
      return Map<String, dynamic>.from(item as Map);
    }).toList();
  }

  static Future<Map<String, int>> getTransactionSummary() async {
    final response = await _request('GET', '/transactions/summary');
    final data = response['data'];
    if (data is! Map) return {'income': 0, 'expense': 0, 'balance': 0};
    return {
      'income': _parseMoney(data['income']),
      'expense': _parseMoney(data['expense']),
      'balance': _parseMoney(data['balance']),
    };
  }

  static Future<void> createGoal({
    required String name,
    required double targetAmount,
    required String deadline,
  }) async {
    await _request(
      'POST',
      '/goals',
      body: {'name': name, 'target_amount': targetAmount, 'deadline': deadline},
    );
  }

  static Future<int> depositToGoal({
    required int goalId,
    required int amount,
  }) async {
    final response = await _request(
      'POST',
      '/goals/$goalId/deposit',
      body: {'amount': amount},
    );
    final data = response['data'];
    if (data is! Map || data['remaining_savings_amount'] is! num) {
      throw Exception('Backend returned an invalid savings allocation balance');
    }
    return (data['remaining_savings_amount'] as num).round();
  }

  static Future<Map<String, dynamic>> allocateSavingsToGoals({
    required List<Map<String, int>> allocations,
  }) async {
    final response = await _request(
      'POST',
      '/goals/allocate',
      body: {'allocations': allocations},
    );
    final data = response['data'];
    if (data is! Map ||
        data['remaining_savings_amount'] is! num ||
        data['goals'] is! List) {
      throw Exception('Backend returned an invalid savings allocation');
    }
    return Map<String, dynamic>.from(data);
  }

  static Future<Map<String, int>> transferGoalAmount({
    required int sourceGoalId,
    required int targetGoalId,
    required int amount,
  }) async {
    final response = await _request(
      'POST',
      '/goals/$sourceGoalId/transfer',
      body: {'target_goal_id': targetGoalId, 'amount': amount},
    );
    final data = response['data'];
    if (data is! Map ||
        data['source_goal'] is! Map ||
        data['target_goal'] is! Map) {
      throw Exception('Backend returned invalid transferred goal balances');
    }
    final source = data['source_goal'] as Map;
    final target = data['target_goal'] as Map;
    if (source['current_amount'] is! num || target['current_amount'] is! num) {
      throw Exception('Backend returned invalid transferred goal balances');
    }
    return {
      'source_current_amount': (source['current_amount'] as num).round(),
      'target_current_amount': (target['current_amount'] as num).round(),
    };
  }

  static Future<void> updateGoal({
    required int id,
    required String name,
    required int targetAmount,
    required String deadline,
  }) async {
    await _request(
      'PUT',
      '/goals/$id',
      body: {'name': name, 'target_amount': targetAmount, 'deadline': deadline},
    );
  }

  static Future<void> deleteGoal({required int id}) async {
    await _request('DELETE', '/goals/$id');
  }

  static Future<void> saveOnboarding({
    required double income,
    required double dailyExpense,
    required String biggestExpense,
    required String habit,
  }) async {
    await _request(
      'PUT',
      '/users/onboarding',
      body: {
        'income': income,
        'daily_expense': dailyExpense,
        'biggest_expense': biggestExpense,
        'consumption_habit': habit,
      },
    );
  }

  static Future<Map<String, dynamic>> getFinancialAdvice() {
    return _request('GET', '/ai/advice');
  }
}
