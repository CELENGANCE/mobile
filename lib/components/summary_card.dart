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
      return const Color(0xffffe3ef);
    }

    return const Color(0xffE8F0EA);
  }

  Color getIconColor() {
    if (title == "Income") {
      return const Color(0xff2E7D32);
    }

    if (title == "Expense") {
      return const Color(0xffC2185B);
    }

    return const Color(0xff063B1E);
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 700;

    return Container(
      width: isMobile ? 150 : 170,

      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(22),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),

            blurRadius: 18,

            offset: const Offset(0, 7),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Container(
            width: 44,

            height: 44,

            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [getIconBackground(), Colors.white],

                begin: Alignment.topLeft,

                end: Alignment.bottomRight,
              ),

              borderRadius: BorderRadius.circular(14),
            ),

            child: Icon(icon, size: 22, color: getIconColor()),
          ),

          const SizedBox(height: 18),

          Text(
            title,

            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),

          const SizedBox(height: 6),

          FittedBox(
            fit: BoxFit.scaleDown,

            alignment: Alignment.centerLeft,

            child: Text(
              value,

              style: const TextStyle(
                fontSize: 18,

                fontWeight: FontWeight.bold,

                color: Color(0xff063B1E),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
