import 'package:flutter/material.dart';

import 'transaction_screen.dart';

import '../services/transaction_service.dart';
import '../services/ai_analyzer.dart';

import '../widgets/cashflow_chart.dart';

import '../components/summary_card.dart';
import '../components/goal_card.dart';
import '../components/insight_card.dart';

String formatRupiah(String angka) {
  int nilai = int.tryParse(angka) ?? 0;

  return nilai.toString().replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),

    (Match m) => '${m[1]}.',
  );
}

class DashboardScreen extends StatelessWidget {
  final String name;

  final String goal;

  final String price;

  final String duration;

  final String income;

  final String daily;

  const DashboardScreen({
    super.key,

    required this.name,

    required this.goal,

    required this.price,

    required this.duration,

    required this.income,

    required this.daily,
  });

  double calculateProgress() {
    int target = int.tryParse(price) ?? 0;

    int saving =
        (int.tryParse(income) ?? 0) - TransactionService.getTotalExpense();

    if (target == 0) {
      return 0;
    }

    double progress = saving / target;

    if (progress > 1) {
      return 1;
    }

    return progress;
  }

  @override
  Widget build(BuildContext context) {
    int totalExpense = TransactionService.getTotalExpense();

    int remainingMoney = (int.tryParse(income) ?? 0) - totalExpense;

    return Scaffold(
      appBar: AppBar(title: const Text("Dashboard")),

      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Text(
                "Halo, $name 👋",

                style: const TextStyle(
                  fontSize: 24,

                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                "Target Finansial",

                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 10),

              GoalCard(
                goal: goal,

                price: "Rp${formatRupiah(price)}",

                duration: duration,

                progress: calculateProgress(),
              ),

              const SizedBox(height: 20),

              const Text(
                "Ringkasan Keuangan",

                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              SingleChildScrollView(
                scrollDirection: Axis.horizontal,

                child: Row(
                  children: [
                    SummaryCard(
                      title: "Income",

                      value: "Rp${formatRupiah(income)}",

                      icon: Icons.account_balance_wallet,
                    ),

                    const SizedBox(width: 12),

                    SummaryCard(
                      title: "Expense",

                      value: "Rp${formatRupiah(totalExpense.toString())}",

                      icon: Icons.money_off,
                    ),

                    const SizedBox(width: 12),

                    SummaryCard(
                      title: "Balance",

                      value: "Rp${formatRupiah(remainingMoney.toString())}",

                      icon: Icons.savings,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                "Cashflow Analysis 📊",

                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      const Text(
                        "Distribusi Pengeluaran",

                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),

                      const SizedBox(height: 20),

                      CashflowChart(
                        data: TransactionService.getCategorySummary(),
                      ),

                      const SizedBox(height: 20),

                      Text(
                        "Pengeluaran terbesar: "
                        "${TransactionService.getBiggestCategory()}",
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                "AI Financial Insight 🤖",

                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              InsightCard(
                insight: AIAnalyzer.generateInsight(
                  income: int.tryParse(income) ?? 0,

                  expense: TransactionService.getTotalExpense(),

                  targetPrice: int.tryParse(price) ?? 0,

                  duration: int.tryParse(duration) ?? 1,

                  biggestCategory: TransactionService.getBiggestCategory(),
                ),
              ),

              const SizedBox(height: 20),

              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,

                    MaterialPageRoute(
                      builder: (context) => const TransactionScreen(),
                    ),
                  );
                },

                child: const Text("Tambah Transaksi"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
