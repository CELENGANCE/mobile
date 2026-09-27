import 'package:flutter/material.dart';

import 'dashboard_screen.dart';
import '../services/api_service.dart';

class FinancialProfileScreen extends StatefulWidget {
  final String name;
  final String goal;
  final String price;
  final String duration;

  const FinancialProfileScreen({
    super.key,
    required this.name,
    required this.goal,
    required this.price,
    required this.duration,
  });

  @override
  State<FinancialProfileScreen> createState() => _FinancialProfileScreenState();
}

class _FinancialProfileScreenState extends State<FinancialProfileScreen> {
  final TextEditingController incomeController = TextEditingController();

  final TextEditingController dailyController = TextEditingController();

  final TextEditingController biggestController = TextEditingController();

  final TextEditingController habitController = TextEditingController();

  Future<void> submitProfile() async {
    try {
      await ApiService.saveOnboarding(
        income: double.tryParse(incomeController.text) ?? 0,
        dailyExpense: double.tryParse(dailyController.text) ?? 0,
        biggestExpense: biggestController.text,
        habit: habitController.text,
      );
    } catch (exception) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(exception.toString())));
      return;
    }

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DashboardScreen(
          name: widget.name,
          goal: widget.goal,
          price: widget.price,
          duration: widget.duration,
          income: incomeController.text,
          daily: dailyController.text,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Profil Keuangan")),

      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,

            children: [
              const Text(
                "Ceritakan kondisi keuangan kamu",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 20),

              TextField(
                controller: incomeController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "Pendapatan per bulan",
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 12),

              TextField(
                controller: dailyController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "Pengeluaran harian",
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 12),

              TextField(
                controller: biggestController,
                decoration: const InputDecoration(
                  labelText: "Pengeluaran terbesar",
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 12),

              TextField(
                controller: habitController,
                decoration: const InputDecoration(
                  labelText: "Kebiasaan konsumsi",
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: submitProfile,

                child: const Text("Lanjut Analisis"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
