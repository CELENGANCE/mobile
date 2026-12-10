import 'dart:async';

import 'package:flutter/material.dart';

import '../services/api_service.dart';
import 'dashboard_screen.dart';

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

class _AIAnalysisScreenState extends State<AIAnalysisScreen> {
  double progress = 0;
  Timer? _progressTimer;
  String? errorMessage;
  bool loading = true;
  bool _analysisStarted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => startAnalysis());
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    super.dispose();
  }

  Future<void> startAnalysis() async {
    if (!mounted || _analysisStarted) return;

    _analysisStarted = true;
    _progressTimer?.cancel();

    setState(() {
      loading = true;
      errorMessage = null;
      progress = 0;
    });

    _progressTimer = Timer.periodic(const Duration(milliseconds: 300), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        progress = (progress + 0.1).clamp(0.0, 0.9);
      });
    });

    try {
      final response = await ApiService.getFinancialAdvice();
      final advice = response['data'];

      if (advice is! Map) {
        throw const FormatException('Backend returned an invalid AI analysis');
      }

      _progressTimer?.cancel();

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
      _progressTimer?.cancel();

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
    return Scaffold(
      backgroundColor: Colors.white,

      body: Stack(
        children: [
          // Pink radial blur ellipse — top-right (matching login screen style)
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 360,
              height: 360,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFFC6D5).withValues(alpha: 0.45),
              ),
            ),
          ),

          // Main content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),

              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,

                children: [
                  // Center circle — pink light bg with pink icon
                  Container(
                    width: 120,

                    height: 120,

                    decoration: BoxDecoration(
                      shape: BoxShape.circle,

                      color: const Color(0xFFFFEEF2),

                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFF788D)
                              .withValues(alpha: 0.15),

                          blurRadius: 30,
                        ),
                      ],
                    ),

                    child: const Icon(
                      Icons.auto_awesome,

                      size: 60,

                      color: Color(0xFFFF788D),
                    ),
                  ),

                  const SizedBox(height: 35),

                  const Text(
                    'AI is analyzing\n'
                    'your financial profile',

                    textAlign: TextAlign.center,

                    style: TextStyle(
                      fontSize: 30,

                      height: 1.15,

                      fontWeight: FontWeight.w800,

                      fontFamily: 'Inter',

                      color: Color(0xFF0B2B16),
                    ),
                  ),

                  const SizedBox(height: 15),

                  const Text(
                    'Creating personalized insights\n'
                    'based on your financial goal',

                    textAlign: TextAlign.center,

                    style: TextStyle(
                      color: Color(0xFF667085),
                      fontFamily: 'Inter',
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 35),

                  Container(
                    padding: const EdgeInsets.all(20),

                    decoration: BoxDecoration(
                      color: Colors.white,

                      borderRadius: BorderRadius.circular(24),

                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),

                          blurRadius: 24,

                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),

                    child: Column(
                      children: [
                        // Progress bar
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),

                          child: LinearProgressIndicator(
                            value: progress,

                            minHeight: 10,

                            color: const Color(0xFF0B2B16),

                            backgroundColor: const Color(0xFFE8F2E9),
                          ),
                        ),

                        const SizedBox(height: 25),

                        AnalysisItem(
                          text: 'Income pattern',
                          done: progress > .2,
                        ),

                        AnalysisItem(
                          text: 'Spending habit',
                          done: progress > .5,
                        ),

                        AnalysisItem(
                          text: 'Goal feasibility',

                          done: progress > .8,
                        ),
                        if (errorMessage != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            errorMessage!,
                            style: const TextStyle(color: Colors.red),
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: loading ? null : startAnalysis,
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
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
    return Container(
      margin: const EdgeInsets.only(bottom: 12),

      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: const Color(0xFFF7F9F7),

        borderRadius: BorderRadius.circular(14),
      ),

      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle : Icons.circle_outlined,

            color: done ? const Color(0xFF28B446) : const Color(0xFFD0D5DD),
          ),

          const SizedBox(width: 12),

          Text(
            text,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontFamily: 'Inter',
              color: Color(0xFF0B2B16),
            ),
          ),
        ],
      ),
    );
  }
}
