import 'package:flutter/material.dart';

class SummaryCard extends StatelessWidget {
  final String title;

  final String value;

  final IconData icon;

  const SummaryCard({
    super.key,

    required this.title,

    required this.value,

    required this.icon,
  });

  Color getIconBackground() {
    if (title == "Income") {
      return Colors.green.shade50;
    }

    if (title == "Expense") {
      return Colors.red.shade50;
    }

    return Colors.blue.shade50;
  }

  Color getIconColor() {
    if (title == "Income") {
      return Colors.green;
    }

    if (title == "Expense") {
      return Colors.red;
    }

    return Colors.blue;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(18),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Container(
            padding: const EdgeInsets.all(10),

            decoration: BoxDecoration(
              color: getIconBackground(),

              borderRadius: BorderRadius.circular(12),
            ),

            child: Icon(icon, size: 26, color: getIconColor()),
          ),

          const SizedBox(height: 16),

          Text(
            title,

            style: TextStyle(
              fontSize: 13,

              color: Colors.grey.shade600,

              fontWeight: FontWeight.w500,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            value,

            maxLines: 1,

            overflow: TextOverflow.ellipsis,

            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
