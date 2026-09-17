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
    bool isOnTrack = progress >= 0.5;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),

                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,

                    borderRadius: BorderRadius.circular(12),
                  ),

                  child: const Icon(Icons.flag_rounded, color: Colors.blue),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Text(
                    goal,

                    style: const TextStyle(
                      fontSize: 20,

                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,

              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    const Text(
                      "Target",

                      style: TextStyle(fontSize: 13, color: Colors.grey),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      price,

                      style: const TextStyle(
                        fontSize: 16,

                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,

                  children: [
                    const Text(
                      "Durasi",

                      style: TextStyle(fontSize: 13, color: Colors.grey),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      "$duration bulan",

                      style: const TextStyle(
                        fontSize: 16,

                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 20),

            ClipRRect(
              borderRadius: BorderRadius.circular(10),

              child: LinearProgressIndicator(value: progress, minHeight: 10),
            ),

            const SizedBox(height: 10),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,

              children: [
                Text(
                  "${(progress * 100).toStringAsFixed(0)}% tercapai",

                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,

                    vertical: 5,
                  ),

                  decoration: BoxDecoration(
                    color: isOnTrack
                        ? Colors.green.shade50
                        : Colors.orange.shade50,

                    borderRadius: BorderRadius.circular(20),
                  ),

                  child: Text(
                    isOnTrack ? "On Track" : "Perlu Fokus",

                    style: TextStyle(
                      fontSize: 12,

                      fontWeight: FontWeight.bold,

                      color: isOnTrack ? Colors.green : Colors.orange,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
