import 'package:flutter/material.dart';

class InsightCard extends StatelessWidget {
  final String insight;

  const InsightCard({super.key, required this.insight});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.blue.shade50,

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Icon(Icons.smart_toy, size: 32),

            const SizedBox(width: 12),

            Expanded(
              child: Text(insight, style: const TextStyle(fontSize: 15)),
            ),
          ],
        ),
      ),
    );
  }
}
