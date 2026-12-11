import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppBackground extends StatelessWidget {
  final Widget child;

  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Base background
        const ColoredBox(color: AppColors.background),

        // Vibrant pink glow - top right
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(1.0, -0.9),
                radius: 0.85,
                colors: [
                  AppColors.pink.withValues(alpha: 0.55),
                  AppColors.softPink.withValues(alpha: 0.22),
                  AppColors.softPink.withValues(alpha: 0),
                ],
                stops: const [0.0, 0.45, 1.0],
              ),
            ),
          ),
        ),

        // Mint green glow - bottom left
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-0.9, 1.0),
                radius: 0.9,
                colors: [
                  AppColors.mint.withValues(alpha: 0.85),
                  AppColors.mint.withValues(alpha: 0.30),
                  AppColors.mint.withValues(alpha: 0),
                ],
                stops: const [0.0, 0.45, 1.0],
              ),
            ),
          ),
        ),

        // Screen content
        child,
      ],
    );
  }
}
