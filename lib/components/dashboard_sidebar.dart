import 'package:flutter/material.dart';

class DashboardSidebar extends StatelessWidget {
  const DashboardSidebar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,

      padding: const EdgeInsets.all(20),

      decoration: const BoxDecoration(color: Colors.white),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Container(
                width: 36,

                height: 36,

                decoration: BoxDecoration(
                  color: const Color(0xff123524),

                  borderRadius: BorderRadius.circular(10),
                ),

                child: const Icon(Icons.star, color: Colors.white, size: 20),
              ),

              const SizedBox(width: 12),

              const Text(
                "Celengance",

                style: TextStyle(
                  fontSize: 20,

                  fontWeight: FontWeight.bold,

                  color: Color(0xff123524),
                ),
              ),
            ],
          ),

          const SizedBox(height: 35),

          _menuItem(icon: Icons.dashboard, title: "Dashboard", active: true),

          _menuItem(icon: Icons.track_changes, title: "Financial Goals"),

          _menuItem(icon: Icons.receipt_long, title: "Transactions"),

          _menuItem(icon: Icons.bar_chart, title: "Analytics"),

          _menuItem(icon: Icons.auto_awesome, title: "AI Insight"),

          _menuItem(icon: Icons.description, title: "Reports"),

          _menuItem(icon: Icons.settings, title: "Settings"),
        ],
      ),
    );
  }

  Widget _menuItem({
    required IconData icon,

    required String title,

    bool active = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),

      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),

      decoration: BoxDecoration(
        color: active ? const Color(0xffE4F0E7) : Colors.transparent,

        borderRadius: BorderRadius.circular(14),
      ),

      child: Row(
        children: [
          Icon(icon, size: 22, color: const Color(0xff123524)),

          const SizedBox(width: 14),

          Text(
            title,

            style: TextStyle(
              fontSize: 15,

              color: const Color(0xff123524),

              fontWeight: active ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
