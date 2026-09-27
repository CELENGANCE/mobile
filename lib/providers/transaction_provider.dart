import 'package:flutter/material.dart';

import '../models/transaction_model.dart';

class TransactionProvider extends ChangeNotifier {
  final List<TransactionModel> _transactions = [];

  List<TransactionModel> get transactions => List.unmodifiable(_transactions);

  void addTransaction({
    required String name,

    required int amount,

    required String category,
  }) {
    _transactions.add(
      TransactionModel(name: name, amount: amount, category: category),
    );

    notifyListeners();
  }

  void deleteTransaction(int index) {
    _transactions.removeAt(index);

    notifyListeners();
  }

  int getTotalExpense() {
    return _transactions.fold(0, (total, item) => total + item.amount);
  }

  Map<String, int> getCategorySummary() {
    Map<String, int> summary = {};

    for (final item in _transactions) {
      summary[item.category] = (summary[item.category] ?? 0) + item.amount;
    }

    return summary;
  }

  String getBiggestCategory() {
    if (_transactions.isEmpty) {
      return "No transactions yet";
    }

    final summary = getCategorySummary();

    String biggest = summary.keys.first;

    for (final category in summary.keys) {
      if (summary[category]! > summary[biggest]!) {
        biggest = category;
      }
    }

    return biggest;
  }
}
