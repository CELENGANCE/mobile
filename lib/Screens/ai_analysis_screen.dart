import 'dart:async';

import 'package:flutter/material.dart';

import 'financial_profile_screen.dart';

class AIAnalysisScreen extends StatefulWidget {
  final String name;

  final String goal;

  final String price;

  final String duration;

  const AIAnalysisScreen({
    super.key,

    required this.name,

    required this.goal,

    required this.price,

    required this.duration,
  });

  @override
  State<AIAnalysisScreen> createState() => _AIAnalysisScreenState();
}

class _AIAnalysisScreenState extends State<AIAnalysisScreen> {
  double progress = 0;

  @override
  void initState() {
    super.initState();

    startAnalysis();
  }

  void startAnalysis() {
    Timer.periodic(const Duration(milliseconds: 500), (timer) {
      setState(() {
        progress += 0.2;
      });

      if (progress >= 1) {
        timer.cancel();

        Navigator.pushReplacement(
          context,

          MaterialPageRoute(
            builder: (context) => FinancialProfileScreen(
              name: widget.name,

              goal: widget.goal,

              price: widget.price,

              duration: widget.duration,
            ),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF7FAF7),

      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),

          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,

            children: [
              Container(
                width: 100,

                height: 100,

                decoration: const BoxDecoration(
                  color: Color(0xffE4F1E6),

                  shape: BoxShape.circle,
                ),

                child: const Icon(
                  Icons.auto_awesome,

                  size: 50,

                  color: Color(0xff063B1E),
                ),
              ),

              const SizedBox(height: 40),

              const Text(
                "Analyzing your\nFinancial Profile",

                textAlign: TextAlign.center,

                style: TextStyle(
                  fontSize: 32,

                  fontWeight: FontWeight.bold,

                  color: Color(0xff063B1E),
                ),
              ),

              const SizedBox(height: 15),

              const Text(
                "Our AI is analyzing your financial\n"
                "behavior and creating insights",

                textAlign: TextAlign.center,

                style: TextStyle(fontSize: 15, color: Colors.grey),
              ),

              const SizedBox(height: 45),

              LinearProgressIndicator(
                value: progress,

                minHeight: 10,

                borderRadius: BorderRadius.circular(20),

                color: const Color(0xff063B1E),

                backgroundColor: Colors.grey.shade200,
              ),

              const SizedBox(height: 40),

              AnalysisItem(text: "Income pattern", done: progress > 0.2),

              AnalysisItem(text: "Spending habit", done: progress > 0.5),

              AnalysisItem(text: "Goal feasibility", done: progress > 0.8),
            ],
          ),
        ),
      ),
    );
  }
}

class AnalysisItem extends StatelessWidget {
  final String text;

  final bool done;

  const AnalysisItem({super.key, required this.text, required this.done});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),

      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle : Icons.circle_outlined,

            color: done ? Colors.green : Colors.grey,
          ),

          const SizedBox(width: 12),

          Text(text, style: const TextStyle(fontSize: 16)),
        ],
      ),
    );
  }
}
