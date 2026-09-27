import 'package:flutter/material.dart';

class InsightCard extends StatelessWidget {
  final String insight;

  const InsightCard({super.key, required this.insight});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: const Color(0xffE8F0EA),

        borderRadius: BorderRadius.circular(22),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Container(
                width: 42,

                height: 42,

                decoration: BoxDecoration(
                  color: const Color(0xff063B1E),

                  borderRadius: BorderRadius.circular(14),
                ),

                child: const Icon(
                  Icons.auto_awesome,

                  color: Colors.white,

                  size: 22,
                ),
              ),

              const SizedBox(width: 14),

              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      "AI Financial Insight",

                      style: TextStyle(
                        fontSize: 16,

                        fontWeight: FontWeight.bold,

                        color: Color(0xff063B1E),
                      ),
                    ),

                    Text(
                      "Personalized recommendation",

                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Container(
            width: double.infinity,

            padding: const EdgeInsets.all(14),

            decoration: BoxDecoration(
              color: Colors.white,

              borderRadius: BorderRadius.circular(16),
            ),

            child: Text(
              insight,

              style: const TextStyle(
                fontSize: 15,

                height: 1.5,

                color: Color(0xff123524),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
