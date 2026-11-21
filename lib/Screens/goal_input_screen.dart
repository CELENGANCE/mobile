import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../services/api_service.dart';
import '../widgets/celengance_header.dart';
import 'financial_profile_screen.dart';

class GoalInputScreen extends ConsumerStatefulWidget {
  final bool returnToGoals;

  const GoalInputScreen({super.key, this.returnToGoals = false});

  @override
  ConsumerState<GoalInputScreen> createState() => _GoalInputScreenState();
}

class _GoalInputScreenState extends ConsumerState<GoalInputScreen> {
  final TextEditingController _goalController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  DateTime _targetDate = DateTime.now().add(const Duration(days: 365));
  String _category = 'House';
  bool _saving = false;

  final List<Map<String, dynamic>> _categories = [
    {'label': 'House', 'icon': Icons.home_rounded},
    {'label': 'Vehicle', 'icon': Icons.directions_car_rounded},
    {'label': 'Emergency', 'icon': Icons.shield_rounded},
    {'label': 'Travel', 'icon': Icons.flight_takeoff_rounded},
    {'label': 'Investment', 'icon': Icons.trending_up_rounded},
    {'label': 'Custom', 'icon': Icons.add_rounded},
  ];

  Future<void> _submitGoal() async {
    final rawTarget = _priceController.text
        .replaceAll('.', '')
        .replaceAll(',', '')
        .replaceAll('Rp', '')
        .trim();
    final target = double.tryParse(rawTarget);

    if (_goalController.text.trim().isEmpty || target == null || target <= 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete goal title and target amount'),
        ),
      );
      return;
    }

    final today = DateTime.now();
    final duration =
        ((_targetDate.year - today.year) * 12 + _targetDate.month - today.month)
            .clamp(1, 600);

    setState(() => _saving = true);

    try {
      final token =
          ref.read(authProvider).token ?? await ApiService.readToken();
      if ((token ?? '').isNotEmpty) {
        await ApiService.createGoal(
          name: '$_category: ${_goalController.text.trim()}',
          targetAmount: target,
          deadline: _targetDate.toIso8601String().substring(0, 10),
        );
        await ref.read(goalsProvider.notifier).loadFromApi();
      }
    } catch (_) {
      // Continue locally even if offline/backend fails
    }

    if (!mounted) return;

    final currentUser = ref.read(authProvider).name ?? 'Amril';
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => FinancialProfileScreen(
          name: currentUser,
          goal: '$_category: ${_goalController.text.trim()}',
          price: target.toInt().toString(),
          duration: duration.toString(),
        ),
      ),
    );

    setState(() => _saving = false);
  }

  void _skip() {
    final currentUser = ref.read(authProvider).name ?? 'Amril';
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => FinancialProfileScreen(
          name: currentUser,
          goal: 'My Financial Goal',
          price: '10000000',
          duration: '12',
        ),
      ),
    );
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _targetDate,
      firstDate: DateTime.now().add(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: Color(0xFF0B2B16)),
        ),
        child: child!,
      ),
    );
    if (date != null) setState(() => _targetDate = date);
  }

  @override
  void dispose() {
    _goalController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const forest = Color(0xFF0B2B16);
    const subtitleGrey = Color(0xFF667085);
    final currentUser = ref.watch(authProvider).name ?? 'JD';

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // ============================================================
          // BACKGROUND BLURRED RADIAL GRADIENT ELLIPSES
          // ============================================================
          // Top-Left Mint Ellipse
          Positioned(
            top: -140,
            left: -200,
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
            bottom: -100,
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
                // Top Header (CelenganceHeader)
                CelenganceHeader(name: currentUser, showMenu: true),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(32),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.fromLTRB(
                                22,
                                28,
                                22,
                                28,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(32),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  width: 0.8,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x260B2B16),
                                    blurRadius: 60,
                                    offset: Offset(0, 20),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // ========================================
                                  // STEP INDICATOR + STEPPER BAR
                                  // ========================================
                                  const Text(
                                    'Step 1 of 3',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: forest,
                                    ),
                                  ),

                                  const SizedBox(height: 10),

                                  // 3-segment stepper bar
                                  Row(
                                    children: [
                                      // Active segment
                                      Expanded(
                                        child: Container(
                                          height: 4,
                                          decoration: BoxDecoration(
                                            color: forest,
                                            borderRadius: BorderRadius.circular(
                                              100,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      // Inactive segment 2
                                      Expanded(
                                        child: Container(
                                          height: 4,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE8EEE9),
                                            borderRadius: BorderRadius.circular(
                                              100,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      // Inactive segment 3
                                      Expanded(
                                        child: Container(
                                          height: 4,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE8EEE9),
                                            borderRadius: BorderRadius.circular(
                                              100,
                                            ),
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
                                    'Let\'s define your\nfinancial destination',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 28,
                                      fontWeight: FontWeight.w700,
                                      height: 1.25,
                                      letterSpacing: -0.3,
                                      color: forest,
                                    ),
                                  ),

                                  const SizedBox(height: 10),

                                  const Text(
                                    'Tell us your goal and let our AI create a personalized financial strategy for you',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w400,
                                      height: 1.5,
                                      color: subtitleGrey,
                                    ),
                                  ),

                                  const SizedBox(height: 22),

                                  // ========================================
                                  // CATEGORY CHIPS / CARDS
                                  // ========================================
                                  LayoutBuilder(
                                    builder: (context, constraints) {
                                      final cardWidth =
                                          (constraints.maxWidth - 20) / 3;
                                      return Wrap(
                                        spacing: 10,
                                        runSpacing: 10,
                                        children: _categories.map((cat) {
                                          return _categoryCard(
                                            label: cat['label'] as String,
                                            icon: cat['icon'] as IconData,
                                            width: cardWidth,
                                          );
                                        }).toList(),
                                      );
                                    },
                                  ),

                                  const SizedBox(height: 24),

                                  // ========================================
                                  // INPUT: GOAL TITLE
                                  // ========================================
                                  const Text(
                                    'Goal Title',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: forest,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  _inputField(
                                    controller: _goalController,
                                    hintText: 'e.g., Buy a House, Honda PCX',
                                  ),

                                  const SizedBox(height: 16),

                                  // ========================================
                                  // INPUT: TARGET AMOUNT
                                  // ========================================
                                  const Text(
                                    'Target Amount',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: forest,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  _inputField(
                                    controller: _priceController,
                                    hintText: 'Rp 0',
                                    keyboardType: TextInputType.number,
                                  ),

                                  const SizedBox(height: 16),

                                  // ========================================
                                  // INPUT: TARGET DATE
                                  // ========================================
                                  const Text(
                                    'Target Date',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: forest,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  GestureDetector(
                                    onTap: _selectDate,
                                    child: Container(
                                      height: 50,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(15),
                                        border: Border.all(
                                          color: const Color(0xFFD0D0D0),
                                          width: 1.6,
                                        ),
                                      ),
                                      alignment: Alignment.centerLeft,
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.calendar_today_rounded,
                                            size: 18,
                                            color: Color(0xFF939393),
                                          ),
                                          const SizedBox(width: 10),
                                          Container(
                                            width: 1,
                                            height: 20,
                                            color: const Color(0xFFD0D0D0),
                                          ),
                                          const SizedBox(width: 10),
                                          Text(
                                            '${_targetDate.day.toString().padLeft(2, '0')}/'
                                            '${_targetDate.month.toString().padLeft(2, '0')}/'
                                            '${_targetDate.year}',
                                            style: const TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w500,
                                              color: Colors.black87,
                                            ),
                                          ),
                                          const Spacer(),
                                          const Icon(
                                            Icons.expand_more_rounded,
                                            color: Color(0xFF939393),
                                            size: 22,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 28),

                                  // ========================================
                                  // NAVIGATION BUTTONS
                                  // ========================================
                                  Row(
                                    children: [
                                      // Back button
                                      SizedBox(
                                        width: 80,
                                        height: 48,
                                        child: OutlinedButton(
                                          onPressed: () =>
                                              Navigator.maybePop(context),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: forest,
                                            side: const BorderSide(
                                              color: forest,
                                              width: 1.4,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(15),
                                            ),
                                            padding: EdgeInsets.zero,
                                          ),
                                          child: const Text(
                                            'Back',
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: forest,
                                            ),
                                          ),
                                        ),
                                      ),

                                      const Spacer(),

                                      // Skip For Now button
                                      SizedBox(
                                        height: 48,
                                        child: OutlinedButton(
                                          onPressed: _skip,
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: forest,
                                            side: const BorderSide(
                                              color: forest,
                                              width: 1.4,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(15),
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                            ),
                                          ),
                                          child: const Text(
                                            'Skip For Now',
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: forest,
                                            ),
                                          ),
                                        ),
                                      ),

                                      const SizedBox(width: 10),

                                      // Next button
                                      SizedBox(
                                        height: 48,
                                        child: ElevatedButton(
                                          onPressed: _saving
                                              ? null
                                              : _submitGoal,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: forest,
                                            foregroundColor: Colors.white,
                                            elevation: 0,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(15),
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 20,
                                            ),
                                          ),
                                          child: _saving
                                              ? const SizedBox(
                                                  width: 18,
                                                  height: 18,
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        color: Colors.white,
                                                      ),
                                                )
                                              : const Text(
                                                  'Next →',
                                                  style: TextStyle(
                                                    fontFamily: 'Inter',
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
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

  // ==================================================================
  // WIDGET HELPER: CATEGORY CARD
  // ==================================================================
  Widget _categoryCard({
    required String label,
    required IconData icon,
    required double width,
  }) {
    final selected = _category == label;
    const forest = Color(0xFF0B2B16);
    const unselectedBg = Color(0xFFE8EEE9);
    const unselectedText = Color(0xFF0B2B16);

    return GestureDetector(
      onTap: () => setState(() => _category = label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: width,
        height: 107,
        decoration: BoxDecoration(
          color: selected ? forest : unselectedBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? forest : const Color(0xFFD0D0D0),
            width: selected ? 1.8 : 1.0,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: selected
                    ? Colors.white.withValues(alpha: 0.18)
                    : Colors.white.withValues(alpha: 0.7),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                color: selected ? Colors.white : forest,
                size: 22,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? Colors.white : unselectedText,
                letterSpacing: -0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================================================================
  // WIDGET HELPER: INPUT FIELD
  // ==================================================================
  Widget _inputField({
    required TextEditingController controller,
    required String hintText,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return SizedBox(
      height: 50,
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
          color: Colors.black87,
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 14.5,
            fontWeight: FontWeight.w400,
            color: Color(0xFF939393),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          isCollapsed: true,
          filled: true,
          fillColor: Colors.white,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(color: Color(0xFFD0D0D0), width: 1.6),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(color: Color(0xFF0B2B16), width: 1.6),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(color: Color(0xFFD0D0D0), width: 1.6),
          ),
        ),
      ),
    );
  }
}
