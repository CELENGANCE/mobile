import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'transaction_screen.dart';

import '../providers/transaction_provider.dart';
import '../services/ai_analyzer.dart';

import '../widgets/cashflow_chart.dart';

import '../components/summary_card.dart';
import '../components/goal_card.dart';
import '../components/insight_card.dart';
import '../components/dashboard_sidebar.dart';
import '../components/dashboard_header.dart';
import '../components/financial_health_card.dart';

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

  double calculateProgress(int totalExpense) {
    int target = int.tryParse(price) ?? 0;

    int saving = (int.tryParse(income) ?? 0) - totalExpense;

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
    final transactionProvider = context.watch<TransactionProvider>();

    int totalExpense = transactionProvider.getTotalExpense();

    int remainingMoney = (int.tryParse(income) ?? 0) - totalExpense;

    return LayoutBuilder(
      builder: (context, constraints) {
        bool isMobile = constraints.maxWidth < 700;

        return Scaffold(
          drawer: isMobile ? const Drawer(child: DashboardSidebar()) : null,

          body: Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.topRight,

                radius: 1.2,

                colors: [Color(0xffffe3ef), Colors.white],
              ),
            ),

            child: Row(
              children: [
                if (!isMobile) const DashboardSidebar(),

                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      SliverAppBar(
                        floating: true,

                        elevation: 0,

                        backgroundColor: Colors.transparent,

                        foregroundColor: Colors.black,

                        leading: isMobile
                            ? Builder(
                                builder: (context) {
                                  return IconButton(
                                    icon: const Icon(Icons.menu),

                                    onPressed: () {
                                      Scaffold.of(context).openDrawer();
                                    },
                                  );
                                },
                              )
                            : null,

                        title: const Text(
                          "Dashboard",

                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),

                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isMobile ? 12 : 24,

                            vertical: 16,
                          ),

                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,

                            children: [
                              DashboardHeader(name: name),

                              const SizedBox(height: 30),

                              const FinancialHealthCard(score: 85),

                              const SizedBox(height: 30),

                              const Text(
                                "Financial Goal",

                                style: TextStyle(
                                  fontSize: 18,

                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              const SizedBox(height: 10),

                              GoalCard(
                                goal: goal,

                                price: "Rp${formatRupiah(price)}",

                                duration: duration,

                                progress: calculateProgress(totalExpense),
                              ),

                              const SizedBox(height: 20),

                              const Text(
                                "Financial Summary",

                                style: TextStyle(
                                  fontSize: 18,

                                  fontWeight: FontWeight.bold,
                                ),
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

                                      value:
                                          "Rp${formatRupiah(totalExpense.toString())}",

                                      icon: Icons.money_off,
                                    ),

                                    const SizedBox(width: 12),

                                    SummaryCard(
                                      title: "Balance",

                                      value:
                                          "Rp${formatRupiah(remainingMoney.toString())}",

                                      icon: Icons.savings,
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 20),

                              const Text(
                                "Cashflow Analysis",

                                style: TextStyle(
                                  fontSize: 18,

                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              const SizedBox(height: 12),

                              Container(
                                padding: const EdgeInsets.all(16),

                                decoration: BoxDecoration(
                                  color: Colors.white,

                                  borderRadius: BorderRadius.circular(20),

                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.05),

                                      blurRadius: 20,

                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),

                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,

                                  children: [
                                    const Text(
                                      "Expense Distribution",

                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),

                                    const SizedBox(height: 20),

                                    CashflowChart(
                                      data: transactionProvider
                                          .getCategorySummary(),
                                    ),

                                    const SizedBox(height: 20),

                                    Text(
                                      "Highest Expense: "
                                      "${transactionProvider.getBiggestCategory()}",
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 20),

                              const Text(
                                "AI Financial Insight",

                                style: TextStyle(
                                  fontSize: 18,

                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              const SizedBox(height: 12),

                              InsightCard(
                                insight: AIAnalyzer.generateInsight(
                                  income: int.tryParse(income) ?? 0,

                                  expense: totalExpense,

                                  targetPrice: int.tryParse(price) ?? 0,

                                  duration: int.tryParse(duration) ?? 1,

                                  biggestCategory: transactionProvider
                                      .getBiggestCategory(),
                                ),
                              ),

                              const SizedBox(height: 20),

                              SizedBox(
                                width: double.infinity,

                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xff063B1E),

                                    foregroundColor: Colors.white,

                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),

                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),

                                  onPressed: () {
                                    Navigator.push(
                                      context,

                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const TransactionScreen(),
                                      ),
                                    );
                                  },

                                  child: const Text("Add Transaction"),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
