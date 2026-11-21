import 'package:flutter/material.dart';

import '../Screens/transaction_screen.dart';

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
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(24),

      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xff063B1E), Color(0xff0A5A32)],

          begin: Alignment.topLeft,

          end: Alignment.bottomRight,
        ),

        borderRadius: BorderRadius.circular(28),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),

            blurRadius: 25,

            offset: const Offset(0, 12),
          ),
        ],
      ),

      child: Stack(
        children: [
          Positioned(
            right: -30,

            top: -30,

            child: Container(
              width: 120,

              height: 120,

              decoration: BoxDecoration(
                shape: BoxShape.circle,

                color: const Color(0xffffd6e8).withValues(alpha: 0.25),
              ),
            ),
          ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,

                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      const Text(
                        "Financial Health",

                        style: TextStyle(color: Colors.white70, fontSize: 15),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        "$score",

                        style: const TextStyle(
                          color: Colors.white,

                          fontSize: 52,

                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      Text(
                        getStatus(),

                        style: const TextStyle(
                          color: Color(0xffFFD6E8),

                          fontSize: 18,

                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),

                  Container(
                    width: 90,

                    height: 90,

                    decoration: BoxDecoration(
                      shape: BoxShape.circle,

                      border: Border.all(color: Colors.white, width: 5),
                    ),

                    child: Center(
                      child: Text(
                        "$score%",

                        style: const TextStyle(
                          color: Colors.white,

                          fontSize: 18,

                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              Container(
                padding: const EdgeInsets.all(14),

                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),

                  borderRadius: BorderRadius.circular(18),
                ),

                child: const Row(
                  children: [
                    Icon(Icons.auto_awesome, color: Color(0xffffd6e8)),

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

              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,

                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,

                    foregroundColor: const Color(0xff063B1E),

                    padding: const EdgeInsets.symmetric(vertical: 15),

                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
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

                  child: const Text(
                    "Add Transaction",

                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
