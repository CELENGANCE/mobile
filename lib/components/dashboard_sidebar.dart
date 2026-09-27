import 'package:flutter/material.dart';

class DashboardSidebar extends StatelessWidget {
  const DashboardSidebar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250,

      padding: const EdgeInsets.all(22),

      decoration: const BoxDecoration(
        color: Colors.white,

        border: Border(right: BorderSide(color: Color(0xffEEEEEE))),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          // LOGO

          Row(
            children: [
              Container(
                width: 40,

                height: 40,

                decoration: BoxDecoration(
                  color: const Color(0xff063B1E),

                  borderRadius: BorderRadius.circular(12),
                ),

                child: const Icon(
                  Icons.savings_rounded,

                  color: Colors.white,

                  size: 22,
                ),
              ),

              const SizedBox(width: 12),

              const Text(
                "Celengance",

                style: TextStyle(
                  fontSize: 20,

                  fontWeight: FontWeight.bold,

                  color: Color(0xff063B1E),
                ),
              ),
            ],
          ),

          const SizedBox(height: 40),

          const Text(
            "MENU",

            style: TextStyle(
              fontSize: 11,

              color: Colors.grey,

              fontWeight: FontWeight.bold,

              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 15),

          _menuItem(
            icon: Icons.dashboard_rounded,

            title: "Dashboard",

            active: true,
          ),

          _menuItem(icon: Icons.flag_rounded, title: "Financial Goals"),

          _menuItem(icon: Icons.receipt_long_rounded, title: "Transactions"),

          _menuItem(icon: Icons.analytics_rounded, title: "Analytics"),

          _menuItem(
            icon: Icons.auto_awesome_rounded,

            title: "AI Insight",

            highlight: true,
          ),

          const SizedBox(height: 30),

          const Text(
            "SYSTEM",

            style: TextStyle(
              fontSize: 11,

              color: Colors.grey,

              fontWeight: FontWeight.bold,

              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 15),

          _menuItem(icon: Icons.description_outlined, title: "Reports"),

          _menuItem(icon: Icons.settings_outlined, title: "Settings"),

          const Spacer(),

          Container(
            padding: const EdgeInsets.all(14),

            decoration: BoxDecoration(
              color: const Color(0xffE8F0EA),

              borderRadius: BorderRadius.circular(18),
            ),

            child: const Row(
              children: [
                Icon(Icons.auto_awesome, color: Color(0xff063B1E), size: 20),

                SizedBox(width: 10),

                Expanded(
                  child: Text(
                    "AI is helping you reach your goal",

                    style: TextStyle(fontSize: 12, color: Color(0xff063B1E)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuItem({
    required IconData icon,

    required String title,

    bool active = false,

    bool highlight = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),

      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),

      decoration: BoxDecoration(
        color: active
            ? const Color(0xffE4F1E6)
            : highlight
            ? const Color(0xffffe3ef)
            : Colors.transparent,

        borderRadius: BorderRadius.circular(14),
      ),

      child: Row(
        children: [
          Icon(
            icon,

            size: 21,

            color: active || highlight
                ? const Color(0xff063B1E)
                : Colors.grey.shade700,
          ),

          const SizedBox(width: 14),

          Text(
            title,

            style: TextStyle(
              fontSize: 15,

              color: const Color(0xff123524),

              fontWeight: active || highlight
                  ? FontWeight.bold
                  : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
