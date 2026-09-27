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

    final isMobile = MediaQuery.of(context).size.width < 600;

    return Container(
      width: double.infinity,

      padding: EdgeInsets.all(isMobile ? 16 : 20),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(24),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),

            blurRadius: 15,

            offset: const Offset(0, 5),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Container(
                width: 44,

                height: 44,

                decoration: BoxDecoration(
                  color: const Color(0xffE4F1E6),

                  borderRadius: BorderRadius.circular(14),
                ),

                child: const Icon(Icons.flag_rounded, color: Color(0xff063B1E)),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    const Text(
                      "Saving Goal",

                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    ),

                    Text(
                      goal,

                      maxLines: 2,

                      overflow: TextOverflow.ellipsis,

                      style: const TextStyle(
                        fontSize: 19,

                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 350) {
                return Column(
                  children: [
                    _infoItem("Target", price),

                    const SizedBox(height: 12),

                    _infoItem("Duration", "$duration months"),
                  ],
                );
              }

              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,

                children: [
                  _infoItem("Target", price),

                  _infoItem("Duration", "$duration months"),
                ],
              );
            },
          ),

          const SizedBox(height: 22),

          ClipRRect(
            borderRadius: BorderRadius.circular(20),

            child: LinearProgressIndicator(
              value: progress,

              minHeight: 10,

              backgroundColor: const Color(0xffE8EFEA),

              color: const Color(0xff063B1E),
            ),
          ),

          const SizedBox(height: 12),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,

            children: [
              Flexible(
                child: Text(
                  "${(progress * 100).toStringAsFixed(0)}% completed",

                  overflow: TextOverflow.ellipsis,

                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),

              const SizedBox(width: 8),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,

                  vertical: 6,
                ),

                decoration: BoxDecoration(
                  color: isOnTrack
                      ? const Color(0xffE4F1E6)
                      : const Color(0xffFFF4E5),

                  borderRadius: BorderRadius.circular(20),
                ),

                child: Text(
                  isOnTrack ? "On Track" : "Need Focus",

                  style: TextStyle(
                    fontSize: 12,

                    fontWeight: FontWeight.bold,

                    color: isOnTrack
                        ? const Color(0xff2E7D32)
                        : Colors.orange.shade700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoItem(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(title, style: const TextStyle(color: Colors.grey, fontSize: 13)),

        const SizedBox(height: 5),

        Text(
          value,

          overflow: TextOverflow.ellipsis,

          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
