import 'package:flutter/material.dart';

import '../theme/app_background.dart';
import '../theme/app_colors.dart';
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
  final TextEditingController incomeController = TextEditingController();

  final TextEditingController dailyController = TextEditingController();

  final TextEditingController biggestController = TextEditingController();

  final TextEditingController habitController = TextEditingController();

  bool _loading = false;

  Future<void> submitProfile() async {
    if (_loading) return;

    final income = double.tryParse(
      incomeController.text.replaceAll('.', '').replaceAll(',', '').trim(),
    );

    final daily = double.tryParse(
      dailyController.text.replaceAll('.', '').replaceAll(',', '').trim(),
    );

    final biggestExpense = biggestController.text.trim();
    final habit = habitController.text.trim();

    String? validationError;

    // VALIDATE FINANCIAL DATA
    if (income == null || !income.isFinite || income < 0) {
      validationError = 'Please enter a valid monthly income.';
    } else if (daily == null || !daily.isFinite || daily < 0) {
      validationError = 'Please enter a valid daily expense.';
    } else if (biggestExpense.isEmpty) {
      validationError = 'Please enter your biggest expense.';
    } else if (habit.isEmpty) {
      validationError = 'Please describe your spending habit.';
    }

    if (validationError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(validationError),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );

      return;
    }

    FocusScope.of(context).unfocus();

    setState(() => _loading = true);

    try {
      await ApiService.saveOnboarding(
        income: income!,
        dailyExpense: daily!,
        biggestExpense: biggestExpense,
        habit: habit,
      );

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => AIAnalysisScreen(
            name: widget.name,
            goal: widget.goal,
            price: widget.price,
            duration: widget.duration,
            income: income.toInt().toString(),
            daily: daily.toInt().toString(),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to save your financial profile. Please try again.',
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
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
    return Scaffold(
      backgroundColor: AppColors.background,

      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              CelenganceHeader(
                name: widget.name,
                backgroundColor: Colors.transparent,
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 30),

                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),

                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [
                          // STEP INDICATOR
                          const Text(
                            'Step 2 of 3',

                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),

                          const SizedBox(height: 10),

                          Row(
                            children: List.generate(
                              3,
                              (index) => Expanded(
                                child: Container(
                                  height: 6,

                                  margin: EdgeInsets.only(
                                    right: index == 2 ? 0 : 5,
                                  ),

                                  decoration: BoxDecoration(
                                    color: index < 2
                                        ? const Color(0xFF82998A)
                                        : AppColors.border,

                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 24),

                          // HEADINGS
                          const Text(
                            'Your Financial\nProfile',

                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                              letterSpacing: -0.6,
                              height: 1.25,
                            ),
                          ),

                          const SizedBox(height: 14),

                          const Text(
                            'Tell us about your finances so our AI '
                            'can create a personalized financial strategy.',

                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                              height: 1.6,
                            ),
                          ),

                          const SizedBox(height: 24),

                          // FINANCIAL HEALTH SCORE
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),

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
                                    color: AppColors.primary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),

                                const SizedBox(height: 10),

                                Row(
                                  children: [
                                    const Text(
                                      '--',

                                      style: TextStyle(
                                        fontSize: 36,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primary,
                                      ),
                                    ),

                                    const SizedBox(width: 14),

                                    Flexible(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),

                                        decoration: BoxDecoration(
                                          color: AppColors.mint,
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),

                                        child: const Text(
                                          'Pending Analysis',

                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.emerald,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 10),

                                const Text(
                                  'Complete your financial profile '
                                  'to discover your financial health score.',

                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 18),

                          // MONTHLY CASHFLOW
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),

                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.8),

                              borderRadius: BorderRadius.circular(20),

                              border: Border.all(
                                color: AppColors.border.withValues(alpha: 0.5),
                              ),
                            ),

                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,

                              children: [
                                const Text(
                                  'Monthly Cashflow',

                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),

                                const SizedBox(height: 18),

                                _miniField(
                                  label: 'Monthly Income (Rp)',
                                  controller: incomeController,
                                ),

                                const SizedBox(height: 14),

                                _miniField(
                                  label: 'Daily Expense (Rp)',
                                  controller: dailyController,
                                ),

                                const SizedBox(height: 14),

                                _miniField(
                                  label: 'Biggest Expense',
                                  controller: biggestController,
                                  keyboardType: TextInputType.text,
                                ),

                                const SizedBox(height: 14),

                                _miniField(
                                  label: 'Spending Habit',
                                  controller: habitController,
                                  keyboardType: TextInputType.text,
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 28),

                          // NAVIGATION
                          Row(
                            children: [
                              OutlinedButton(
                                onPressed: () => Navigator.maybePop(context),

                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primary,

                                  side: BorderSide(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.70,
                                    ),
                                    width: 1.0,
                                  ),

                                  minimumSize: const Size(80, 48),
                                  padding: EdgeInsets.zero,

                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                ),

                                child: const Text(
                                  'Back',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),

                              const Spacer(),

                              ElevatedButton(
                                onPressed: _loading ? null : submitProfile,

                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,

                                  foregroundColor: Colors.white,
                                  elevation: 0,

                                  minimumSize: const Size(96, 46),

                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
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
                                    : const Text('Next →'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniField({
    required String label,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.number,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(
          label,

          style: const TextStyle(
            fontSize: 12,
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 8),

        TextField(
          controller: controller,
          keyboardType: keyboardType,
          enabled: !_loading,

          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),

          decoration: InputDecoration(
            hintText: keyboardType == TextInputType.number
                ? '0'
                : label == 'Biggest Expense'
                ? 'e.g., Food & Dining'
                : 'e.g., Regular dining out',

            hintStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: AppColors.textSecondary,
            ),

            filled: true,
            fillColor: Colors.white,

            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 15,
            ),

            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),

              borderSide: const BorderSide(color: AppColors.border),
            ),

            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),

              borderSide: const BorderSide(
                color: AppColors.emerald,
                width: 1.5,
              ),
            ),

            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }
}
