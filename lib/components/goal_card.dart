import 'package:flutter/material.dart';

class GoalCard extends StatelessWidget {
  final String goal;

  final String price;

  final String duration;

  final double progress;

  const GoalCard({
    super.key,

    required this.goal,

    required this.price,

    required this.duration,

    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              goal,

              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Text("Harga Target: $price"),

            const SizedBox(height: 8),

            Text("Durasi: $duration bulan"),

            const SizedBox(height: 12),

            LinearProgressIndicator(value: progress),

            const SizedBox(height: 8),

            Text("Progress ${(progress * 100).toStringAsFixed(0)}%"),
          ],
        ),
      ),
    );
  }
}
