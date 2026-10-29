import 'package:flutter/material.dart';

import 'login_screen.dart';

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen>
    with TickerProviderStateMixin {
  late AnimationController controller;
  late AnimationController floatController;

  late Animation<double> fadeAnimation;
  late Animation<Offset> slideAnimation;
  late Animation<double> scaleAnimation;
  late Animation<double> floatAnimation;

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    fadeAnimation = CurvedAnimation(parent: controller, curve: Curves.easeIn);

    slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: controller, curve: Curves.easeOut));

    scaleAnimation = Tween<double>(
      begin: 0.85,
      end: 1,
    ).animate(CurvedAnimation(parent: controller, curve: Curves.easeOutBack));

    controller.forward();

    floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    floatAnimation = Tween<double>(begin: -8, end: 8).animate(
      CurvedAnimation(parent: floatController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Mint radial blur ellipse — top-right
          Positioned(
            top: -80,
            right: -80,
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFB8DCC0).withValues(alpha: 0.45),
              ),
            ),
          ),

          // Main content
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: FadeTransition(
                opacity: fadeAnimation,
                child: SlideTransition(
                  position: slideAnimation,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // NAVBAR
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              // Logo mark: dark green circle with ✦ text
                              Container(
                                width: 36,
                                height: 36,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF0B2B16),
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: Text(
                                    '✦',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      height: 1,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(width: 10),

                              const Text(
                                'Celengance',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'Inter',
                                  color: Color(0xFF0B2B16),
                                ),
                              ),
                            ],
                          ),

                          const Icon(Icons.menu, color: Color(0xFF0B2B16)),
                        ],
                      ),

                      const SizedBox(height: 55),

                      // BADGE
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF73D785).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'AI-Powered Financial Assistant',
                          style: TextStyle(
                            color: Color(0xFF3F7D4A),
                            fontSize: 13,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      const Text(
                        'Your Intelligent\nFinancial Companion',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 38,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'Inter',
                          color: Color(0xFF0B2B16),
                        ),
                      ),

                      const SizedBox(height: 18),

                      const Text(
                        'Analyze your financial habits,\n'
                        'create smarter strategies,\n'
                        'and achieve your goals with AI guidance.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.5,
                          fontFamily: 'Inter',
                          color: Color(0xFF667085),
                        ),
                      ),

                      const SizedBox(height: 30),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0B2B16),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            textStyle: const TextStyle(
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const LoginScreen(),
                              ),
                            );
                          },
                          child: const Text('Start Planning →'),
                        ),
                      ),

                      const SizedBox(height: 45),

                      // DASHBOARD MOCKUP
                      AnimatedBuilder(
                        animation: floatAnimation,
                        builder: (context, child) {
                          return Transform.translate(
                            offset: Offset(0, floatAnimation.value),
                            child: child,
                          );
                        },
                        child: ScaleTransition(
                          scale: scaleAnimation,
                          child: Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(28),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.06),
                                  blurRadius: 25,
                                  offset: const Offset(0, 12),
                                ),
                              ],
                            ),

                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Financial Health',
                                  style: TextStyle(
                                    color: Color(0xFF667085),
                                    fontFamily: 'Inter',
                                    fontSize: 13,
                                  ),
                                ),

                                const SizedBox(height: 10),

                                Row(
                                  children: [
                                    const Text(
                                      '82',
                                      style: TextStyle(
                                        fontSize: 42,
                                        fontWeight: FontWeight.w800,
                                        fontFamily: 'Inter',
                                        color: Color(0xFF0B2B16),
                                      ),
                                    ),

                                    const SizedBox(width: 12),

                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF73D785).withValues(alpha: 0.3),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: const Text(
                                        'Excellent',
                                        style: TextStyle(
                                          color: Color(0xFF3F7D4A),
                                          fontFamily: 'Inter',
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 25),

                                Container(
                                  height: 80,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE8F2E9),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.show_chart,
                                      size: 40,
                                      color: Color(0xFF0B2B16),
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 20),

                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: const [
                                    _MiniStat(title: 'Income', value: 'Rp12.5M'),
                                    _MiniStat(title: 'Expense', value: 'Rp8.3M'),
                                    _MiniStat(title: 'Saving', value: 'Rp4.2M'),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 35),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: const [
                          _StatItem(number: '10K+', label: 'Goals'),
                          _StatItem(number: '95%', label: 'Satisfied'),
                          _StatItem(number: '24/7', label: 'AI Help'),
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
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String title;
  final String value;

  const _MiniStat({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF667085),
            fontSize: 12,
            fontFamily: 'Inter',
          ),
        ),

        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontFamily: 'Inter',
            fontSize: 14,
            color: Color(0xFF0B2B16),
          ),
        ),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  final String number;
  final String label;

  const _StatItem({required this.number, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          number,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            fontFamily: 'Inter',
            color: Color(0xFF0B2B16),
          ),
        ),

        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF667085),
            fontFamily: 'Inter',
          ),
        ),
      ],
    );
  }
}
