import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_background.dart';
import '../theme/app_colors.dart';

class InternetConnectionLostScreen extends StatelessWidget {
  final VoidCallback onRetry;

  const InternetConnectionLostScreen({super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: AppBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              children: [
                // HEADER
                Row(
                  children: [
                    SvgPicture.asset(
                      'assets/images/celengance_icon.svg',
                      width: 30,
                      height: 30,
                    ),

                    const SizedBox(width: 8),

                    const Text(
                      'Celengance',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        letterSpacing: -0.4,
                      ),
                    ),

                    const Spacer(),

                    const Icon(
                      Icons.notifications_none_rounded,
                      color: AppColors.primary,
                      size: 25,
                    ),

                    const SizedBox(width: 16),

                    const Icon(
                      Icons.account_circle_outlined,
                      color: AppColors.primary,
                      size: 28,
                    ),
                  ],
                ),

                const SizedBox(height: 64),

                // ERROR TITLE
                const Text(
                  'Internet Connection Lost',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),

                const SizedBox(height: 10),

                // DESCRIPTION
                const Text(
                  'Please reconnect to the internet and try again.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 22),

                // RETRY BUTTON
                SizedBox(
                  width: 140,
                  height: 42,
                  child: FilledButton(
                    onPressed: onRetry,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Try Again',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
