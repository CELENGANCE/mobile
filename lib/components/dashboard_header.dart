import 'package:flutter/material.dart';

class DashboardHeader extends StatelessWidget {
  final String name;

  const DashboardHeader({super.key, required this.name});

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 700;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(
                    "Good Morning 👋",

                    style: TextStyle(
                      fontSize: isMobile ? 13 : 15,

                      color: Colors.grey.shade600,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    name.isEmpty ? "User" : name,

                    maxLines: 1,

                    overflow: TextOverflow.ellipsis,

                    style: TextStyle(
                      fontSize: isMobile ? 24 : 28,

                      fontWeight: FontWeight.bold,

                      color: const Color(0xff063B1E),
                    ),
                  ),
                ],
              ),
            ),

            Container(
              width: 46,

              height: 46,

              decoration: BoxDecoration(
                color: Colors.white,

                borderRadius: BorderRadius.circular(16),

                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),

                    blurRadius: 15,

                    offset: const Offset(0, 5),
                  ),
                ],
              ),

              child: const Icon(
                Icons.notifications_none_rounded,

                color: Color(0xff063B1E),
              ),
            ),
          ],
        ),

        SizedBox(height: isMobile ? 20 : 25),

        Container(
          height: 52,

          decoration: BoxDecoration(
            color: Colors.white,

            borderRadius: BorderRadius.circular(18),

            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),

                blurRadius: 15,

                offset: const Offset(0, 6),
              ),
            ],
          ),

          child: TextField(
            decoration: InputDecoration(
              hintText: "Search financial insights...",

              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),

              prefixIcon: const Icon(
                Icons.search_rounded,

                color: Color(0xff063B1E),
              ),

              border: InputBorder.none,

              contentPadding: const EdgeInsets.symmetric(vertical: 15),
            ),
          ),
        ),
      ],
    );
  }
}
