import 'dart:async';

import 'package:flutter/material.dart';

import '../widgets/celengance_header.dart';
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
      backgroundColor: Colors.white,

      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topRight,

            radius: 1.2,

            colors: [Color(0xffffe3ef), Colors.white],
          ),
        ),

        child: SafeArea(
          child: Stack(
            children: [
              CelenganceHeader(
                name: widget.name,
                backgroundColor: Colors.transparent,
              ),
              Padding(
                padding: const EdgeInsets.only(top: 64),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 120,

                        height: 120,

                        decoration: BoxDecoration(
                          shape: BoxShape.circle,

                          color: const Color(0xffE4F1E6),

                          boxShadow: [
                            BoxShadow(
                              color: Colors.green.withOpacity(.15),

                              blurRadius: 30,
                            ),
                          ],
                        ),

                        child: const Icon(
                          Icons.auto_awesome,

                          size: 60,

                          color: Color(0xff063B1E),
                        ),
                      ),

                      const SizedBox(height: 35),

                      const Text(
                        "AI is analyzing\n"
                        "your financial profile",

                        textAlign: TextAlign.center,

                        style: TextStyle(
                          fontSize: 30,

                          height: 1.15,

                          fontWeight: FontWeight.bold,

                          color: Color(0xff063B1E),
                        ),
                      ),

                      const SizedBox(height: 15),

                      const Text(
                        "Creating personalized insights\n"
                        "based on your financial goal",

                        textAlign: TextAlign.center,

                        style: TextStyle(color: Colors.grey, height: 1.5),
                      ),

                      const SizedBox(height: 35),

                      Container(
                        padding: const EdgeInsets.all(20),

                        decoration: BoxDecoration(
                          color: Colors.white,

                          borderRadius: BorderRadius.circular(24),

                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(.05),

                              blurRadius: 20,
                            ),
                          ],
                        ),

                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(20),

                              child: LinearProgressIndicator(
                                value: progress,

                                minHeight: 10,

                                color: const Color(0xff063B1E),

                                backgroundColor: const Color(0xffE8EFEA),
                              ),
                            ),

                            const SizedBox(height: 25),

                            AnalysisItem(
                              text: "Income pattern",
                              done: progress > .2,
                            ),

                            AnalysisItem(
                              text: "Spending habit",
                              done: progress > .5,
                            ),

                            AnalysisItem(
                              text: "Goal feasibility",

                              done: progress > .8,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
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
    return Container(
      margin: const EdgeInsets.only(bottom: 12),

      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: const Color(0xffF7FAF7),

        borderRadius: BorderRadius.circular(14),
      ),

      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle : Icons.circle_outlined,

            color: done ? Colors.green : Colors.grey,
          ),

          const SizedBox(width: 12),

          Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
