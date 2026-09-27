import 'package:flutter/material.dart';

import '../screens/transaction_screen.dart';

class FinancialHealthCard extends StatelessWidget {
  final int score;

  const FinancialHealthCard({super.key, required this.score});

  String getStatus() {
    if (score >= 80) {
      return "Excellent";
    } else if (score >= 60) {
      return "Good";
    } else {
      return "Needs Attention";
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 600;

        return Container(
          width: double.infinity,

          padding: EdgeInsets.all(isMobile ? 18 : 24),

          decoration: BoxDecoration(
            color: const Color(0xff063B1E),

            borderRadius: BorderRadius.circular(24),
          ),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              if (isMobile)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    _scoreContent(fontSize: 38),

                    const SizedBox(height: 18),

                    _scoreCircle(size: 75),
                  ],
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,

                  children: [
                    _scoreContent(fontSize: 44),

                    _scoreCircle(size: 90),
                  ],
                ),

              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(12),

                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.12),

                  borderRadius: BorderRadius.circular(16),
                ),

                child: const Row(
                  children: [
                    Icon(Icons.auto_awesome, color: Colors.white, size: 20),

                    SizedBox(width: 10),

                    Expanded(
                      child: Text(
                        "AI analyzes your spending behavior and financial progress",

                        style: TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,

                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,

                    side: const BorderSide(color: Colors.white54),

                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),

                  onPressed: () {
                    Navigator.push(
                      context,

                      MaterialPageRoute(
                        builder: (_) => const TransactionScreen(),
                      ),
                    );
                  },

                  child: const Text("Add Transaction"),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _scoreContent({required double fontSize}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        const Text(
          "Financial Health",

          style: TextStyle(color: Colors.white70, fontSize: 15),
        ),

        const SizedBox(height: 10),

        Text(
          "$score",

          style: TextStyle(
            color: Colors.white,

            fontSize: fontSize,

            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 5),

        Text(
          getStatus(),

          style: const TextStyle(
            color: Colors.white,

            fontSize: 20,

            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _scoreCircle({required double size}) {
    return Container(
      width: size,

      height: size,

      decoration: BoxDecoration(
        shape: BoxShape.circle,

        border: Border.all(color: Colors.white, width: 6),
      ),

      child: Center(
        child: Text(
          "$score%",

          style: TextStyle(
            color: Colors.white,

            fontSize: size < 80 ? 16 : 18,

            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
