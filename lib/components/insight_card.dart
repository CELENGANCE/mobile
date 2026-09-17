import 'package:flutter/material.dart';

class InsightCard extends StatelessWidget {
  final String insight;

  const InsightCard({super.key, required this.insight});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.blue.shade50,

      child: Padding(
        padding: const EdgeInsets.all(18),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),

                  decoration: BoxDecoration(
                    color: Colors.blue.shade100,

                    borderRadius: BorderRadius.circular(10),
                  ),

                  child: const Icon(
                    Icons.smart_toy_rounded,

                    size: 24,

                    color: Colors.blue,
                  ),
                ),

                const SizedBox(width: 12),

                const Text(
                  "AI Recommendation",

                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),

            const SizedBox(height: 14),

            Text(insight, style: const TextStyle(fontSize: 15, height: 1.5)),
          ],
        ),
      ),
    );
  }
}
