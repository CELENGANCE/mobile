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

      padding: EdgeInsets.all(isMobile ? 18 : 22),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(26),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),

            blurRadius: 20,

            offset: const Offset(0, 8),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Container(
                width: 48,

                height: 48,

                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xffE4F1E6), Color(0xffffe3ef)],
                  ),

                  borderRadius: BorderRadius.circular(16),
                ),

                child: const Icon(Icons.flag_rounded, color: Color(0xff063B1E)),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      "Saving Goal",

                      style: TextStyle(
                        color: Colors.grey.shade600,

                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      goal.isEmpty ? "My Financial Goal" : goal,

                      maxLines: 2,

                      overflow: TextOverflow.ellipsis,

                      style: const TextStyle(
                        fontSize: 20,

                        fontWeight: FontWeight.bold,

                        color: Color(0xff063B1E),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,

            children: [
              _infoItem("Target", price),

              _infoItem("Duration", "$duration months"),
            ],
          ),

          const SizedBox(height: 24),

          ClipRRect(
            borderRadius: BorderRadius.circular(20),

            child: LinearProgressIndicator(
              value: progress,

              minHeight: 12,

              backgroundColor: const Color(0xffE8EFEA),

              valueColor: const AlwaysStoppedAnimation(Color(0xff063B1E)),
            ),
          ),

          const SizedBox(height: 14),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,

            children: [
              Text(
                "${(progress * 100).toStringAsFixed(0)}% completed",

                style: const TextStyle(
                  fontWeight: FontWeight.w600,

                  color: Color(0xff063B1E),
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,

                  vertical: 7,
                ),

                decoration: BoxDecoration(
                  color: isOnTrack
                      ? const Color(0xffE4F1E6)
                      : const Color(0xffffe3ef),

                  borderRadius: BorderRadius.circular(20),
                ),

                child: Text(
                  isOnTrack ? "On Track" : "Need Focus",

                  style: TextStyle(
                    fontSize: 12,

                    fontWeight: FontWeight.bold,

                    color: isOnTrack
                        ? const Color(0xff2E7D32)
                        : const Color(0xffC2185B),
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
        Text(
          title,

          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
        ),

        const SizedBox(height: 5),

        Text(
          value,

          style: const TextStyle(
            fontSize: 16,

            fontWeight: FontWeight.bold,

            color: Color(0xff063B1E),
          ),
        ),
      ],
    );
  }
}
