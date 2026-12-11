import 'package:flutter/material.dart';

import '../services/api_service.dart';
import 'dashboard_screen.dart';
import '../theme/app_background.dart';
import '../theme/app_colors.dart';

class AIAnalysisScreen extends StatefulWidget {
  final String name;
  final String goal;
  final String price;
  final String duration;
  final String income;
  final String daily;

  const AIAnalysisScreen({
    super.key,
    required this.name,
    required this.goal,
    required this.price,
    required this.duration,
    required this.income,
    required this.daily,
  });

  @override
  State<AIAnalysisScreen> createState() => _AIAnalysisScreenState();
}

class _AIAnalysisScreenState extends State<AIAnalysisScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _orbController;
  late final Animation<double> _orbAnimation;
  double progress = 0;
  String? errorMessage;
  bool loading = true;
  bool _analysisStarted = false;

  @override
  void initState() {
    super.initState();

    _orbController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );

    _orbAnimation = Tween<double>(begin: 0.94, end: 1.06).animate(
      CurvedAnimation(parent: _orbController, curve: Curves.easeInOutSine),
    );

    _orbController.repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) => startAnalysis());
  }

  @override
  void dispose() {
    _orbController.dispose();
    super.dispose();
  }

  Future<void> startAnalysis() async {
    if (!mounted || _analysisStarted) return;

    _analysisStarted = true;

    setState(() {
      loading = true;
      errorMessage = null;
      progress = 0;
    });

    try {
      final response = await ApiService.getFinancialAdvice();
      final advice = response['data'];

      if (advice is! Map) {
        throw const FormatException('Backend returned an invalid AI analysis');
      }

      if (!mounted) return;

      setState(() => progress = 1);

      await Future<void>.delayed(const Duration(milliseconds: 500));

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => DashboardScreen(
            name: widget.name,
            goal: widget.goal,
            price: widget.price,
            duration: widget.duration,
            income: widget.income,
            daily: widget.daily,
            initialAiAdvice: Map<String, dynamic>.from(advice),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        loading = false;
        errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      _analysisStarted = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasError = errorMessage != null;
    final completed = progress >= 1 && !hasError;

    return Scaffold(
      backgroundColor: AppColors.background,

      body: AppBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),

                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight > 48
                        ? constraints.maxHeight - 48
                        : 0.0,
                  ),

                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),

                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,

                        children: [
                          // ANIMATED GLOWING ORB
                          _buildGlowingOrb(),

                          const SizedBox(height: 40),

                          // TITLE
                          Text(
                            hasError
                                ? 'Unable to complete\nanalysis'
                                : completed
                                ? 'Your financial\nplan is ready!'
                                : 'Analyzing your\nfinancial profile',

                            textAlign: TextAlign.center,

                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF52675A),
                              letterSpacing: -0.7,
                              height: 1.25,
                            ),
                          ),

                          const SizedBox(height: 14),

                          // DESCRIPTION
                          Text(
                            hasError
                                ? 'We could not complete your financial analysis. Please try again.'
                                : completed
                                ? 'Preparing your personalized dashboard.'
                                : 'Our AI is analyzing your goals, habits, and financial data to create your personalized plan.',

                            textAlign: TextAlign.center,

                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.6,
                              color: Color(0xFF68756D),
                            ),
                          ),

                          const SizedBox(height: 28),

                          // ANALYSIS CARD
                          Container(
                            width: double.infinity,

                            padding: const EdgeInsets.all(18),

                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.75),

                              borderRadius: BorderRadius.circular(22),

                              border: Border.all(color: Colors.white),

                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x0D0C3C31),
                                  blurRadius: 20,
                                  offset: Offset(0, 6),
                                ),
                              ],
                            ),

                            child: Column(
                              children: [
                                AnalysisItem(
                                  text: 'Understanding income patterns',
                                  done: completed,
                                ),

                                const SizedBox(height: 14),

                                AnalysisItem(
                                  text: 'Analyzing spending habits',
                                  done: completed,
                                ),

                                const SizedBox(height: 14),

                                AnalysisItem(
                                  text: 'Evaluating financial goals',
                                  done: completed,
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 28),

                          // LOADING PROGRESS
                          if (!hasError) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(20),

                              child: LinearProgressIndicator(
                                value: completed ? 1.0 : null,

                                minHeight: 6,
                                color: AppColors.emerald,
                                backgroundColor: AppColors.mint,
                              ),
                            ),

                            const SizedBox(height: 14),

                            Text(
                              completed
                                  ? 'Analysis completed'
                                  : 'Analyzing your profile...',

                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.emerald,
                              ),
                            ),
                          ],

                          // ERROR STATE
                          if (hasError) ...[
                            Container(
                              width: double.infinity,

                              padding: const EdgeInsets.all(14),

                              decoration: BoxDecoration(
                                color: const Color(0xFFFCE5EB),

                                borderRadius: BorderRadius.circular(12),
                              ),

                              child: const Text(
                                'Analysis is currently unavailable. Check your connection and try again.',

                                textAlign: TextAlign.center,

                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.5,
                                  color: Color(0xFFB74562),
                                ),
                              ),
                            ),

                            const SizedBox(height: 16),

                            SizedBox(
                              width: double.infinity,
                              height: 48,

                              child: FilledButton(
                                onPressed: loading ? null : startAnalysis,

                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.primary,

                                  foregroundColor: Colors.white,

                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),

                                child: const Text('Try Again'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // GLOWING ORB
  Widget _buildGlowingOrb() {
    return ScaleTransition(
      scale: _orbAnimation,

      child: Container(
        width: 150,
        height: 150,

        decoration: BoxDecoration(
          shape: BoxShape.circle,

          gradient: const RadialGradient(
            colors: [
              Color(0xFF91B79D),
              Color(0xFFB1D0B9),
              Color(0xFFD8EADB),
              Color(0xFF8BB298),
              Color(0xFFC4DFC8),
            ],

            stops: [0.0, 0.40, 0.65, 0.80, 1.0],
          ),

          boxShadow: [
            BoxShadow(
              color: const Color(0xFF91BD9F).withValues(alpha: 0.45),

              blurRadius: 45,
              spreadRadius: 12,
            ),

            BoxShadow(
              color: AppColors.mint.withValues(alpha: 0.65),

              blurRadius: 65,
              spreadRadius: 18,
            ),
          ],
        ),

        child: const Icon(
          Icons.auto_awesome_rounded,
          size: 72,
          color: Colors.white,
        ),
      ),
    );
  }
}

class AnalysisItem extends StatelessWidget {
  final String text;
  final bool done;

  const AnalysisItem({super.key, required this.text, required this.done});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),

          width: 28,
          height: 28,

          decoration: BoxDecoration(
            shape: BoxShape.circle,

            color: done ? AppColors.mint : const Color(0xFFE8F0E9),
          ),

          child: Icon(
            done ? Icons.check_rounded : Icons.circle_outlined,

            size: 15,

            color: done ? AppColors.emerald : const Color(0xFF9DBDA5),
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Text(
            text,

            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Color(0xFF52675A),
            ),
          ),
        ),
      ],
    );
  }
}
