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
      return const Color(0xffE4F1E6);
    }

    if (title == "Expense") {
      return const Color(0xffffeaea);
    }

    return const Color(0xffE8F0EA);
  }

  Color getIconColor() {
    if (title == "Income") {
      return const Color(0xff2E7D32);
    }

    if (title == "Expense") {
      return Colors.red;
    }

    return const Color(0xff063B1E);
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 700;

    return Container(
      width: isMobile ? 145 : 160,

      padding: EdgeInsets.all(isMobile ? 14 : 18),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(20),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),

            blurRadius: 12,

            offset: const Offset(0, 4),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Container(
            width: 40,

            height: 40,

            decoration: BoxDecoration(
              color: getIconBackground(),

              borderRadius: BorderRadius.circular(12),
            ),

            child: Icon(icon, size: 21, color: getIconColor()),
          ),

          const SizedBox(height: 16),

          Text(
            title,

            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),

          const SizedBox(height: 6),

          FittedBox(
            fit: BoxFit.scaleDown,

            alignment: Alignment.centerLeft,

            child: Text(
              value,

              style: TextStyle(
                fontSize: isMobile ? 16 : 18,

                fontWeight: FontWeight.bold,

                color: const Color(0xff123524),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
