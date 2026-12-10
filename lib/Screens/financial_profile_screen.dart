import 'dart:ui';

import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../widgets/celengance_header.dart';
import 'ai_analysis_screen.dart';

class FinancialProfileScreen extends StatefulWidget {
  final String name;  
  final String goal;
  final String price;
  final String duration;

  const FinancialProfileScreen({
    super.key,
    required this.name,
    required this.goal,
    required this.price,
    required this.duration,
  });

  @override
  State<FinancialProfileScreen> createState() => _FinancialProfileScreenState();
}

class _FinancialProfileScreenState extends State<FinancialProfileScreen> {
  final TextEditingController incomeController = TextEditingController(
    text: '12500000',
  );
  final TextEditingController dailyController = TextEditingController(
    text: '250000',
  );
  final TextEditingController biggestController = TextEditingController(
    text: 'Food & Dining',
  );
  final TextEditingController habitController = TextEditingController(
    text: 'Regular dining out',
  );

  bool _loading = false;

  Future<void> submitProfile() async {
    setState(() => _loading = true);

    final income =
        double.tryParse(
          incomeController.text.replaceAll('.', '').replaceAll(',', ''),
        ) ??
        12500000;
    final daily =
        double.tryParse(
          dailyController.text.replaceAll('.', '').replaceAll(',', ''),
        ) ??
        250000;

    try {
      await ApiService.saveOnboarding(
        income: income,
        dailyExpense: daily,
        biggestExpense: biggestController.text,
        habit: habitController.text,
      );
    } catch (_) {
      // Continue even if backend call fails
    }

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => AIAnalysisScreen(
          name: widget.name,
          goal: widget.goal,
          price: widget.price,
          duration: widget.duration,
          income: income.toString(),
          daily: daily.toString(),
        ),
      ),
    );

    setState(() => _loading = false);
  }

  @override
  void dispose() {
    incomeController.dispose();
    dailyController.dispose();
    biggestController.dispose();
    habitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const forest = Color(0xFF0B2B16);
    const subtitleGrey = Color(0xFF667085);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // ============================================================
          // BACKGROUND BLURRED RADIAL GRADIENT ELLIPSES
          // ============================================================
          // Top-Left Mint Ellipse
          Positioned(
            top: -200,
            left: -220,
            child: IgnorePointer(
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
                child: Container(
                  width: 600,
                  height: 600,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Color(0x73B8DCC0),
                        Color(0x33B8DCC0),
                        Color(0x00FAFAFA),
                      ],
                      stops: [0.0, 0.5, 1.0],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Bottom-Left Pink Ellipse
          Positioned(
            bottom: -120,
            left: -60,
            child: IgnorePointer(
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 90, sigmaY: 90),
                child: Container(
                  width: 550,
                  height: 550,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Color(0x73FFC6D5),
                        Color(0x33FFC6D5),
                        Color(0x00FAFAFA),
                      ],
                      stops: [0.0, 0.5, 1.0],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ============================================================
          // MAIN CONTENT
          // ============================================================
          SafeArea(
            child: Column(
              children: [
                // Top Header
                CelenganceHeader(
                  name: widget.name,
                  showMenu: true,
                  showBell: false,
                ),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 10),

                            // ========================================
                            // STEP 2 OF 3 & STEPPER BAR
                            // ========================================
                            const Text(
                              'Step 2 of 3',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: forest,
                              ),
                            ),

                            const SizedBox(height: 12),

                            // 3 Segments Stepper Bar
                            Row(
                              children: [
                                // Segment 1 — filled (forest)
                                Expanded(
                                  child: Container(
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color: forest,
                                      borderRadius: BorderRadius.circular(100),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                // Segment 2 — active (forest)
                                Expanded(
                                  child: Container(
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color: forest,
                                      borderRadius: BorderRadius.circular(100),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                // Segment 3 — empty
                                Expanded(
                                  child: Container(
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE8EEE9),
                                      borderRadius: BorderRadius.circular(100),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 24),

                            // ========================================
                            // HEADINGS
                            // ========================================
                            const Text(
                              'Your Financial Profile',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                                height: 1.25,
                                letterSpacing: -0.01,
                                color: forest,
                              ),
                            ),

                            const SizedBox(height: 12),

                            const Text(
                              'Here\'s what our AI discovered about your financial situation based on your goal and information',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                height: 1.5,
                                letterSpacing: -0.01,
                                color: subtitleGrey,
                              ),
                            ),

                            const SizedBox(height: 28),

                            // ========================================
                            // FINANCIAL HEALTH SCORE CARD
                            // ========================================
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F2E9),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Financial Health Score',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: forest,
                                      letterSpacing: -0.01,
                                    ),
                                  ),

                                  const SizedBox(height: 16),

                                  // Row: Score 82 + Excellent Pill
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      const Text(
                                        '82',
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 48,
                                          fontWeight: FontWeight.w900,
                                          color: forest,
                                          height: 1.0,
                                          letterSpacing: -0.01,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF73D785)
                                              .withValues(alpha: 0.3),
                                          borderRadius: BorderRadius.circular(
                                            100,
                                          ),
                                        ),
                                        child: const Text(
                                          'Excellent',
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF3F7D4A),
                                            letterSpacing: -0.01,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 16),

                                  // Health habit rows
                                  _HealthRow(
                                    icon: Icons.trending_up_rounded,
                                    title: 'Saving Habit',
                                    subtitle: 'Regular saving every month',
                                  ),
                                  const SizedBox(height: 10),
                                  _HealthRow(
                                    icon: Icons.account_balance_wallet_outlined,
                                    title: 'Budget Control',
                                    subtitle: 'Well within your limits',
                                  ),
                                  const SizedBox(height: 10),
                                  _HealthRow(
                                    icon: Icons.auto_awesome_rounded,
                                    title: 'Financial Goal',
                                    subtitle: 'On track to meet your goal',
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 24),

                            // ========================================
                            // MONTHLY CASHFLOW DETAILS
                            // ========================================
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFFE4EAE5),
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x140B2B16),
                                    blurRadius: 20,
                                    offset: Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'MONTHLY CASHFLOW',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: forest,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  _miniField(
                                    label: 'Monthly Income (Rp)',
                                    controller: incomeController,
                                  ),
                                  const SizedBox(height: 10),
                                  _miniField(
                                    label: 'Daily Expense (Rp)',
                                    controller: dailyController,
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 36),

                            // ========================================
                            // NAVIGATION BUTTONS (Back & Next →)
                            // ========================================
                            Row(
                              children: [
                                // Back Button
                                SizedBox(
                                  width: 80,
                                  height: 50,
                                  child: OutlinedButton(
                                    onPressed: () =>
                                        Navigator.maybePop(context),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: forest,
                                      side: const BorderSide(
                                        color: forest,
                                        width: 1.5,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(15),
                                      ),
                                      padding: EdgeInsets.zero,
                                    ),
                                    child: const Text(
                                      'Back',
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(width: 12),

                                // Next Button — full width of remaining space
                                Expanded(
                                  child: SizedBox(
                                    height: 50,
                                    child: ElevatedButton(
                                      onPressed: _loading
                                          ? null
                                          : submitProfile,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: forest,
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            15,
                                          ),
                                        ),
                                      ),
                                      child: _loading
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : const Text(
                                              'Next →',
                                              style: TextStyle(
                                                fontFamily: 'Inter',
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.white,
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniField({
    required String label,
    required TextEditingController controller,
  }) {
    const forest = Color(0xFF0B2B16);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            color: forest,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFD0D0D0)),
          ),
          alignment: Alignment.centerLeft,
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0B2B16),
            ),
            decoration: const InputDecoration(
              isCollapsed: true,
              border: InputBorder.none,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// HEALTH HABIT ROW WIDGET
// ============================================================
class _HealthRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _HealthRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    const forest = Color(0xFF0B2B16);
    const muted = Color(0xFF667085);

    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: forest, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: forest,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: muted,
                ),
              ),
            ],
          ),
        ),
        const Icon(
          Icons.check_circle_rounded,
          color: Color(0xFF3F7D4A),
          size: 18,
        ),
      ],
    );
  }
}
