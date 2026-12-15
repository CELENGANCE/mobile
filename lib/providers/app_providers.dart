import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';

import 'dart:async';

import '../database/app_database.dart';
import '../services/api_service.dart';

int _parseMoney(dynamic value) =>
    num.tryParse(value?.toString() ?? '')?.round() ?? 0;

class AuthState {
  final String? token;
  final String? name;
  final bool onboardingCompleted;

  const AuthState({this.token, this.name, this.onboardingCompleted = false});

  AuthState copyWith({String? token, String? name, bool? onboardingCompleted}) {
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

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();

  ref.onDispose(() {
    database.close();
  });

  return database;
});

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
  final AppDatabase database;
  StreamSubscription<List<Transaction>>? _transactionSubscription;
  bool _isCreatingTransaction = false;

  TransactionsNotifier(this.database) : super(const []) {
    watchLocalTransactions();
  }
  Future<void> loadFromLocal() async {
    final localTransactions = await database
        .select(database.transactions)
        .get();

    state = localTransactions.map((item) {
      return TransactionItem(
        id: item.id,
        name: item.name,
        amount: item.amount,
        category: item.category,
        type: item.type,
      );
    }).toList();
  }

  Future<void> clearLocalTransactions() async {
    await database.delete(database.transactions).go();
    state = const [];
  }

  void watchLocalTransactions() {
    _transactionSubscription?.cancel();

    _transactionSubscription = database.watchAllTransactions().listen((
      localTransactions,
    ) {
      state = localTransactions.map((item) {
        return TransactionItem(
          id: item.id,
          name: item.name,
          amount: item.amount,
          category: item.category,
          type: item.type,
        );
      }).toList();
    });
  }

  Future<void> loadFromApi({bool fallbackToLocal = true}) async {
    try {
      final apiTransactions = await ApiService.getTransactions();

      final items = apiTransactions.map((item) {
        final description = (item['description'] ?? item['name'] ?? 'Transaksi')
            .toString();
        final amount = _parseMoney(item['amount']);
        final type = (item['type'] ?? 'expense').toString();
        final category =
            (item['category_name'] ?? item['category'] ?? 'Lainnya').toString();
        final id = int.tryParse(item['id']?.toString() ?? '');

        return TransactionItem(
          id: id ?? -1,
          name: description,
          amount: amount,
          category: category,
          type: type,
        );
      }).toList();

      final nowUtc = DateTime.now().toUtc().millisecondsSinceEpoch;
      final validItems = items.where((item) => item.id >= 0).toList();

      await database.saveTransactions(
        validItems.map((item) {
          return database
              .transactionToCompanion(
                id: item.id,
                name: item.name,
                amount: item.amount,
                category: item.category,
                type: item.type,
              )
              .copyWith(lastFetched: Value(nowUtc));
        }).toList(),
      );

      // State diperbarui oleh watchLocalTransactions().
    } catch (e) {
      if (fallbackToLocal) {
        // Use the local cache when the current account's data is unavailable.
        await loadFromLocal();
      } else {
        // Never show a possibly different account's cache on account-sensitive screens.
        await clearLocalTransactions();
        rethrow;
      }
    }
  }

  Future<bool> addTransaction({
    required String name,
    required int amount,
    required String category,
    required String type,
    List<Map<String, int>> goalDebits = const [],
  }) async {
    if (_isCreatingTransaction) return false;
    _isCreatingTransaction = true;
    final normalizedType = type == 'income' ? 'income' : 'expense';
    try {
      await ApiService.createTransaction(
        name: name,
        amount: amount,
        category: category,
        type: normalizedType,
        goalDebits: goalDebits,
      );
      await loadFromApi();
      return true;
    } finally {
      _isCreatingTransaction = false;
    }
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

  @override
  void dispose() {
    _transactionSubscription?.cancel();
    super.dispose();
  }
}

final transactionsProvider =
    StateNotifierProvider<TransactionsNotifier, List<TransactionItem>>(
      (ref) => TransactionsNotifier(ref.watch(appDatabaseProvider)),
    );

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

  void clear() => state = const [];

  Future<void> loadFromApi({bool clearOnError = false}) async {
    try {
      final goals = await ApiService.getGoals();
      state = goals.map((goal) {
        final id = int.tryParse(goal['id']?.toString() ?? '-1') ?? -1;
        final name = (goal['name'] ?? 'Tujuan').toString();
        final targetAmount = _parseMoney(goal['target_amount']);
        final currentAmount = _parseMoney(goal['current_amount']);
        final deadline = (goal['deadline'] ?? DateTime.now().toIso8601String())
            .toString();
        return GoalItem(
          id: id,
          name: name,
          targetAmount: targetAmount,
          currentAmount: currentAmount,
          deadline: deadline,
        );
      }).toList();
    } catch (_) {
      if (clearOnError) state = const [];
      rethrow;
    }
  }

  void syncCurrentAmounts(Map<int, int> amountsByGoalId) {
    state = state.map((goal) {
      final amount = amountsByGoalId[goal.id];
      if (amount == null) return goal;
      return GoalItem(
        id: goal.id,
        name: goal.name,
        targetAmount: goal.targetAmount,
        currentAmount: amount,
        deadline: goal.deadline,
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

  void addContribution({required String name, required int amount}) {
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

final goalsProvider = StateNotifierProvider<GoalsNotifier, List<GoalItem>>((
  ref,
) {
  return GoalsNotifier();
});
