import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/api_service.dart';

int _parseMoney(dynamic value) => num.tryParse(value?.toString() ?? '')?.round() ?? 0;

class AuthState {
  final String? token;
  final String? name;
  final bool onboardingCompleted;

  const AuthState({
    this.token,
    this.name,
    this.onboardingCompleted = false,
  });

  AuthState copyWith({
    String? token,
    String? name,
    bool? onboardingCompleted,
  }) {
    return AuthState(
      token: token ?? this.token,
      name: name ?? this.name,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }
}

class AppStateNotifier extends StateNotifier<AuthState> {
  AppStateNotifier() : super(const AuthState());

  void setAuth({
    required String token,
    required String name,
    bool onboardingCompleted = false,
  }) {
    state = AuthState(
      token: token,
      name: name,
      onboardingCompleted: onboardingCompleted,
    );
  }

  void clearAuth() {
    state = const AuthState();
  }
}

final authProvider = StateNotifierProvider<AppStateNotifier, AuthState>((ref) {
  return AppStateNotifier();
});

class TransactionItem {
  final int id;
  final String name;
  final int amount;
  final String category;
  final String type;

  const TransactionItem({
    required this.id,
    required this.name,
    required this.amount,
    required this.category,
    required this.type,
  });

  Map<String, dynamic> toMap() => {
    'name': name,
    'amount': amount,
    'category': category,
    'type': type,
  };
}

class TransactionsNotifier extends StateNotifier<List<TransactionItem>> {
  TransactionsNotifier() : super(const []);

  Future<void> loadFromApi() async {
    final transactions = await ApiService.getTransactions();
    state = transactions.map((item) {
      final description = (item['description'] ?? item['name'] ?? 'Transaksi').toString();
      final amount = _parseMoney(item['amount']);
      final type = (item['type'] ?? 'expense').toString();
      final category = (item['category_name'] ?? item['category'] ?? 'Lainnya').toString();
      final id = int.tryParse(item['id']?.toString() ?? '-1') ?? -1;
      return TransactionItem(
        id: id,
        name: description,
        amount: amount,
        category: category,
        type: type,
      );
    }).toList();
  }

  Future<void> addTransaction({
    required String name,
    required int amount,
    required String category,
    required String type,
  }) async {
    final normalizedType = type == 'income' ? 'income' : 'expense';
    await ApiService.createTransaction(
      name: name,
      amount: amount,
      category: category,
      type: normalizedType,
    );
    await loadFromApi();
  }

  Future<void> updateTransaction({
    required int id,
    required String name,
    required int amount,
    required String category,
    required String type,
  }) async {
    await ApiService.updateTransaction(
      id: id,
      name: name,
      amount: amount,
      category: category,
      type: type,
    );
    await loadFromApi();
  }

  Future<void> deleteTransaction({required int id}) async {
    await ApiService.deleteTransaction(id: id);
    await loadFromApi();
  }

  int getTotalExpense() {
    return state
        .where((item) => item.type == 'expense')
        .fold<int>(0, (sum, item) => sum + item.amount);
  }

  int getTotalIncome() {
    return state
        .where((item) => item.type == 'income')
        .fold<int>(0, (sum, item) => sum + item.amount);
  }

  int getSavingAmount(int income) {
    return income + getTotalIncome() - getTotalExpense();
  }

  int getNetBalance() {
    return getTotalIncome() - getTotalExpense();
  }
}

final transactionsProvider =
    StateNotifierProvider<TransactionsNotifier, List<TransactionItem>>((ref) {
  return TransactionsNotifier();
});

class GoalItem {
  final int id;
  final String name;
  final int targetAmount;
  final int currentAmount;
  final String deadline;

  const GoalItem({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    required this.deadline,
  });
}

class GoalsNotifier extends StateNotifier<List<GoalItem>> {
  GoalsNotifier() : super(const []);

  Future<void> loadFromApi() async {
    final goals = await ApiService.getGoals();
    state = goals.map((goal) {
      final id = int.tryParse(goal['id']?.toString() ?? '-1') ?? -1;
      final name = (goal['name'] ?? 'Tujuan').toString();
      final targetAmount = _parseMoney(goal['target_amount']);
      final currentAmount = _parseMoney(goal['current_amount']);
      final deadline = (goal['deadline'] ?? DateTime.now().toIso8601String()).toString();
      return GoalItem(
        id: id,
        name: name,
        targetAmount: targetAmount,
        currentAmount: currentAmount,
        deadline: deadline,
      );
    }).toList();
  }

  Future<void> addGoal({
    required String name,
    required int targetAmount,
    required String deadline,
  }) async {
    await ApiService.createGoal(
      name: name,
      targetAmount: targetAmount.toDouble(),
      deadline: deadline,
    );
    await loadFromApi();
  }

  Future<void> updateGoal({
    required int id,
    required String name,
    required int targetAmount,
    required String deadline,
  }) async {
    await ApiService.updateGoal(
      id: id,
      name: name,
      targetAmount: targetAmount,
      deadline: deadline,
    );
    await loadFromApi();
  }

  Future<void> deleteGoal({required int id}) async {
    await ApiService.deleteGoal(id: id);
    await loadFromApi();
  }

  void addContribution({
    required String name,
    required int amount,
  }) {
    state = [
      for (final goal in state)
        if (goal.name == name)
          GoalItem(
            id: goal.id,
            name: goal.name,
            targetAmount: goal.targetAmount,
            currentAmount: goal.currentAmount + amount,
            deadline: goal.deadline,
          )
        else
          goal,
    ];
  }
}

final goalsProvider = StateNotifierProvider<GoalsNotifier, List<GoalItem>>((ref) {
  return GoalsNotifier();
});
