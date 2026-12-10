import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../providers/app_providers.dart';
import '../services/api_service.dart';
import 'goals_screen.dart';
import 'transaction_screen.dart';
import 'finance_chat_screen.dart';

String formatRupiah(String value) {
  final number = int.tryParse(value) ?? 0;
  return number.toString().replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (match) => '${match[1]}.',
  );
}

class DashboardScreen extends ConsumerStatefulWidget {
  final String name;
  final String goal;
  final String price;
  final String duration;
  final String income;
  final String daily;
  final bool autoAnalyzeWithAI;
  final bool localDemo;

  const DashboardScreen({
    super.key,
    required this.name,
    required this.goal,
    required this.price,
    required this.duration,
    required this.income,
    required this.daily,
    this.autoAnalyzeWithAI = true,
    this.localDemo = false,
  });

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int selectedIndex = 0;
  bool _obscureBalance = false;
  String _selectedPeriod = 'This Month';

  bool _isAiLoading = false;
  String? _aiSummary;
  String? _aiGoalAnalysis;
  String? _aiError;
  List<String> _aiRecommendations = [];
  List<Map<String, dynamic>> _aiAdvice = [];
  Map<String, dynamic>? _aiAllocation;
  Map<String, dynamic>? _financialHealth;
  Map<String, dynamic>? _personality;
  Map<String, int>? _transactionSummary;

  String get name => widget.name;
  String get goal => widget.goal;
  String get price => widget.price;
  String get duration => widget.duration;
  String get income => widget.income;
  String get daily => widget.daily;

  @override
  void initState() {
    super.initState();
    if (!widget.localDemo) {
      _loadTransactionSummary();
      if (widget.autoAnalyzeWithAI) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _loadAiAnalysis());
      }
    }
  }

  Future<void> _loadTransactionSummary() async {
    try {
      final summary = await ApiService.getTransactionSummary();
      if (!mounted) return;
      setState(() => _transactionSummary = summary);
    } catch (_) {
      if (!mounted) return;
      setState(() => _transactionSummary = null);
    }
  }

  Future<void> _loadAiAnalysis() async {
    if (!mounted || _isAiLoading) return;
    setState(() {
      _isAiLoading = true;
      _aiError = null;
    });

    try {
      final response = await ApiService.getFinancialAdvice();
      final responseData = response['data'];
      if (responseData is! Map) {
        throw Exception('Backend returned an invalid AI analysis response');
      }

      final result = responseData['ai_insights'];
      final advice = responseData['advice'];
      final allocation = responseData['ai_allocation'];
      final aiError = responseData['ai_error']?.toString();
      Map<String, dynamic>? aiResult;
      String? plainSummary;
      if (result is Map) {
        aiResult = Map<String, dynamic>.from(result);
      } else if (result is String && result.trim().isNotEmpty) {
        try {
          final decoded = jsonDecode(result);
          if (decoded is Map) {
            aiResult = Map<String, dynamic>.from(decoded);
          } else {
            plainSummary = result;
          }
        } on FormatException {
          plainSummary = result;
        }
      }

      Map<String, dynamic>? health;
      Map<String, dynamic>? personality;
      final additionalErrors = <String>[];
      if (aiError != null && aiError.isNotEmpty) {
        additionalErrors.add('AI recommendation: $aiError');
      }

      try {
        final healthResponse = await ApiService.getFinancialHealth();
        if (healthResponse['data'] is Map) {
          health = Map<String, dynamic>.from(healthResponse['data'] as Map);
        }
      } catch (error) {
        additionalErrors.add(
          'Financial health: ${error.toString().replaceFirst('Exception: ', '')}',
        );
      }

      try {
        final personalityResponse = await ApiService.getPersonalityAnalysis();
        if (personalityResponse['data'] is Map) {
          personality = Map<String, dynamic>.from(
            personalityResponse['data'] as Map,
          );
        }
      } catch (error) {
        additionalErrors.add(
          'Personality: ${error.toString().replaceFirst('Exception: ', '')}',
        );
      }

      if (!mounted) return;

      setState(() {
        _aiError = additionalErrors.isEmpty
            ? null
            : additionalErrors.join('\n');
        if (aiResult != null) {
          _aiSummary = aiResult['summary']?.toString();
          _aiGoalAnalysis = aiResult['goal_analysis']?.toString();
          final recs = aiResult['recommendations'];
          if (recs is List) {
            _aiRecommendations = recs.map((item) => item.toString()).toList();
          }
        } else if (plainSummary != null) {
          _aiSummary = plainSummary;
        }
        if (advice is List) {
          _aiAdvice = advice
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
        }
        if (allocation is Map) {
          _aiAllocation = Map<String, dynamic>.from(allocation);
        }
        _financialHealth = health;
        _personality = personality;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _aiError = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isAiLoading = false);
    }
  }

  void _openMenu() => _scaffoldKey.currentState?.openDrawer();

  @override
  Widget build(BuildContext context) {
    const forest = Color(0xFF0B2B16);
    final authState = ref.watch(authProvider);
    final displayName = authState.name?.isNotEmpty == true
        ? authState.name!
        : (widget.name.isNotEmpty ? widget.name : 'Amril');

    final transactions = ref.watch(transactionsProvider);
    ref.listen(transactionsProvider, (previous, next) {
      if (!widget.localDemo && previous != null && previous != next) {
        _loadTransactionSummary();
        _loadAiAnalysis();
      }
    });
    final transactionIncome = transactions
        .where((item) => item.type == 'income')
        .fold<int>(0, (sum, item) => sum + item.amount);
    final transactionExpense = transactions
        .where((item) => item.type == 'expense')
        .fold<int>(0, (sum, item) => sum + item.amount);

    final currentIncome =
        _transactionSummary?['income'] ??
        (transactionIncome > 0 ? transactionIncome : 12500000);
    final currentExpense =
        _transactionSummary?['expense'] ??
        (transactionExpense > 0 ? transactionExpense : 8300000);
    final currentBalance =
        _transactionSummary?['balance'] ??
        (currentIncome - currentExpense > 0
            ? currentIncome - currentExpense
            : 4200000);

    return Scaffold(
      key: _scaffoldKey,
      drawer: _navigationDrawer(forest, displayName),
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // ============================================================
          // BACKGROUND BLURRED RADIAL GLOW ELLIPSES (Figma Ellipse 4 & 5)
          // ============================================================
          Positioned(
            top: -100,
            right: -100,
            child: IgnorePointer(
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 90, sigmaY: 90),
                child: Container(
                  width: 500,
                  height: 500,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Color(0x73FFC6D5), // rgba(255, 198, 213, 0.45)
                        Color(0x22FFC6D5),
                        Color(0x00FFFFFF),
                      ],
                      stops: [0.0, 0.6, 1.0],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 520,
            left: -200,
            child: IgnorePointer(
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
                child: Container(
                  width: 550,
                  height: 550,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Color(0x73B8DCC0), // rgba(184, 220, 192, 0.45)
                        Color(0x22B8DCC0),
                        Color(0x00FFFFFF),
                      ],
                      stops: [0.0, 0.6, 1.0],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ============================================================
          // TAB CONTENTS
          // ============================================================
          IndexedStack(
            index: selectedIndex,
            children: [
              // Tab 0: Main Dashboard
              _buildDashboardHome(
                forest: forest,
                displayName: displayName,
                balance: currentBalance,
                incomeVal: currentIncome,
                expenseVal: currentExpense,
              ),

              // Tab 1: Wallet / Transactions Screen
              TransactionScreen(onOpenMenu: _openMenu),

              // Tab 2: AI Insights Screen (from Center FAB)
              _AiInsightTab(
                summary: _aiSummary,
                goalAnalysis: _aiGoalAnalysis,
                recommendations: _aiRecommendations,
                advice: _aiAdvice,
                allocation: _aiAllocation,
                financialHealth: _financialHealth,
                personality: _personality,
                isDemo: widget.localDemo,
                isLoading: _isAiLoading,
                error: _aiError,
                onRefresh: _loadAiAnalysis,
                onOpenMenu: _openMenu,
              ),

              // Tab 3: Goals Screen
              GoalsScreen(
                name: displayName,
                goal: goal.isNotEmpty ? goal : 'Erok (Vehicle)',
                price: price.isNotEmpty ? price : '33000000',
                duration: duration.isNotEmpty ? duration : '12',
                income: income.isNotEmpty ? income : '12500000',
                onOpenMenu: _openMenu,
              ),

              // Tab 4: Profile Details
              _ProfileScreen(
                name: displayName,
                income: currentIncome.toString(),
                daily: daily.isNotEmpty ? daily : '250000',
                onOpenMenu: _openMenu,
              ),
            ],
          ),

          // ============================================================
          // FLOATING BOTTOM NAVIGATION BAR
          // ============================================================
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildFloatingBottomNav(forest),
          ),
        ],
      ),
    );
  }

  // ==================================================================
  // MAIN DASHBOARD VIEW (Tab 0)
  // ==================================================================
  Widget _buildDashboardHome({
    required Color forest,
    required String displayName,
    required int balance,
    required int incomeVal,
    required int expenseVal,
  }) {
    const textGrey = Color(0xFF667085);

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          // ==========================================================
          // TOP BAR: Celengance + Bell + Avatar
          // ==========================================================
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Row(
                children: [
                  // Logo Circle with ✦
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: forest,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      '✦',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        height: 1.0,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Celengance',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      color: forest,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),

                  const Spacer(),

                  // Notification Bell with Pink Dot
                  GestureDetector(
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('No new notifications'),
                          duration: Duration(seconds: 1),
                        ),
                      );
                    },
                    child: SizedBox(
                      width: 28,
                      height: 28,
                      child: Stack(
                        children: [
                          const Align(
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.notifications_none_rounded,
                              size: 24,
                              color: Color(0xFF888888),
                            ),
                          ),
                          Positioned(
                            top: 2,
                            right: 2,
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                color: Color(0xFFFF788D),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  // Avatar with Border
                  GestureDetector(
                    onTap: () => setState(() => selectedIndex = 4),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF1A1A1A),
                          width: 1.6,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        displayName.isNotEmpty
                            ? (displayName.length >= 2
                                  ? displayName.substring(0, 2).toUpperCase()
                                  : displayName.substring(0, 1).toUpperCase())
                            : 'JD',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ==========================================================
          // GREETING & CARDS LIST
          // ==========================================================
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 110),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Date
                Text(
                  DateFormat('EEEE, dd MMMM yyyy').format(DateTime.now()),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: textGrey,
                    letterSpacing: -0.01,
                  ),
                ),

                const SizedBox(height: 6),

                // Greeting Headline
                Text(
                  'Good morning, $displayName!',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: forest,
                    letterSpacing: -0.5,
                  ),
                ),

                const SizedBox(height: 4),

                // Subtitle
                const Text(
                  'Here’s your financial overview today',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: textGrey,
                    letterSpacing: -0.01,
                  ),
                ),

                const SizedBox(height: 18),

                // ====================================================
                // 1. BALANCE CARD (With soft green glow & Eye toggle)
                // ====================================================
                _buildBalanceCard(forest, balance),

                const SizedBox(height: 12),

                // ====================================================
                // 2. FINANCIAL HEALTH SCORE PILL CARD
                // ====================================================
                _buildHealthScoreCard(forest),

                const SizedBox(height: 14),

                // ====================================================
                // 3. AI RECOMMENDATION CARD
                // ====================================================
                _buildAiRecommendationCard(),

                const SizedBox(height: 14),

                // ====================================================
                // 4. 2x2 GRID METRICS (Income, Expenses, Savings, Investments)
                // ====================================================
                _buildMetricsGrid(
                  forest: forest,
                  income: incomeVal,
                  expense: expenseVal,
                  savings: balance,
                ),

                const SizedBox(height: 14),

                // ====================================================
                // 5. TOTAL GOALS PROGRESS CARD
                // ====================================================
                _buildTotalGoalsProgressCard(forest),

                const SizedBox(height: 14),

                // ====================================================
                // 6. EXPENSE BREAKDOWN CARD
                // ====================================================
                _buildExpenseBreakdownCard(forest),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  // ==================================================================
  // WIDGET: BALANCE CARD
  // ==================================================================
  Widget _buildBalanceCard(Color forest, int balance) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.8),
          width: 0.8,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x180B2B16), // rgba(11, 43, 22, 0.1)
            blurRadius: 20,
            offset: Offset(0, 5),
          ),
        ],
        gradient: const RadialGradient(
          center: Alignment(-0.6, 0.0),
          radius: 1.5,
          colors: [Color(0x33B8DCC0), Color(0x10B8DCC0), Colors.transparent],
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.account_balance_wallet_outlined,
            size: 20,
            color: Color(0xFF0B2B16),
          ),
          const SizedBox(width: 10),
          Text(
            _obscureBalance
                ? 'Rp ••••••••'
                : 'Rp ${formatRupiah(balance.toString())},00',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: forest,
              letterSpacing: -0.01,
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: () => setState(() => _obscureBalance = !_obscureBalance),
            icon: Icon(
              _obscureBalance
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 20,
              color: Colors.black87,
            ),
            splashRadius: 20,
          ),
        ],
      ),
    );
  }

  // ==================================================================
  // WIDGET: FINANCIAL HEALTH SCORE PILL CARD
  // ==================================================================
  Widget _buildHealthScoreCard(Color forest) {
    final score = num.tryParse(_financialHealth?['score']?.toString() ?? '');
    final category = _financialHealth?['category']?.toString();
    final scoreLabel = score?.round().toString() ?? '--';
    final statusLabel =
        category ??
        (widget.localDemo
            ? 'Demo'
            : _isAiLoading
            ? 'Loading'
            : 'Unavailable');

    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.8),
          width: 0.8,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x180B2B16),
            blurRadius: 20,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          // Heart Icon & Title
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.favorite_border_rounded,
                    size: 14,
                    color: Color(0xFF0B2B16),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Financial Health Score',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: forest,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              const Row(
                children: [
                  Icon(
                    Icons.arrow_upward_rounded,
                    size: 12,
                    color: Color(0xFF28B446),
                  ),
                  SizedBox(width: 3),
                  Text(
                    '5% from last month',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF28B446),
                      letterSpacing: -0.01,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const Spacer(),

          // Excellent Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF73D785).withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.6),
                width: 1.0,
              ),
            ),
            child: Text(
              statusLabel,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF3F7D4A),
                letterSpacing: -0.01,
              ),
            ),
          ),

          const SizedBox(width: 8),

          // Financial health score from the backend.
          Text(
            scoreLabel,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: forest,
              letterSpacing: -0.01,
            ),
          ),
        ],
      ),
    );
  }

  // ==================================================================
  // WIDGET: AI RECOMMENDATION CARD
  // ==================================================================
  Widget _buildAiRecommendationCard() {
    final firstAdvice = _aiAdvice.isNotEmpty ? _aiAdvice.first : null;
    final recommendationTitle = _aiRecommendations.isNotEmpty
        ? _aiRecommendations.first
        : firstAdvice?['title']?.toString();
    final recommendationBody = _aiRecommendations.length > 1
        ? _aiRecommendations[1]
        : firstAdvice?['message']?.toString();
    final recommendation =
        recommendationTitle ??
        (widget.localDemo
            ? 'Login untuk mendapatkan rekomendasi AI'
            : _isAiLoading
            ? 'AI sedang menganalisis keuanganmu...'
            : _aiError != null
            ? 'Rekomendasi belum tersedia'
            : 'Belum ada rekomendasi keuangan');
    final detail =
        recommendationBody ??
        (widget.localDemo
            ? 'Mode Demo tidak terhubung ke backend AI.'
            : _aiError ??
                  _aiSummary ??
                  'Insight akan diperbarui otomatis dari data keuanganmu.');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFAAB7)
            .withValues(alpha: 0.2), // Figma rgba(255, 170, 183, 0.2)
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with ✦ icon
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.8),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Text(
                  '✦',
                  style: TextStyle(
                    color: Color(0xFFFF788D),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.0,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _aiRecommendations.isNotEmpty
                    ? 'AI Recommendation'
                    : 'Financial Recommendation',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFFF788D),
                  letterSpacing: -0.01,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Title
          Text(
            recommendation,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Colors.black,
              height: 1.25,
              letterSpacing: -0.01,
            ),
          ),

          const SizedBox(height: 10),

          // Subtitle & View Insight Button
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  detail,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF8E98A8),
                    height: 1.35,
                    letterSpacing: -0.01,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              InkWell(
                onTap: () => setState(() => selectedIndex = 2),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE97184),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'View Insight →',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                      letterSpacing: -0.01,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==================================================================
  // WIDGET: 2x2 METRICS GRID
  // ==================================================================
  Widget _buildMetricsGrid({
    required Color forest,
    required int income,
    required int expense,
    required int savings,
  }) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _metricCard(
                accentColor: const Color(0xFF28B446),
                title: 'Monthly Income',
                amount: 'Rp ${formatRupiah(income.toString())}',
                trend: '8% from last month',
                isPositive: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _metricCard(
                accentColor: const Color(0xFFFF788D),
                title: 'Monthly Expenses',
                amount: 'Rp ${formatRupiah(expense.toString())}',
                trend: '8% from last month',
                isPositive: false,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _metricCard(
                accentColor: const Color(0xFF3F7D4A),
                title: 'Monthly Savings',
                amount: 'Rp ${formatRupiah(savings.toString())}',
                trend: '20% from last month',
                isPositive: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _metricCard(
                accentColor: const Color(0xFF3F7D4A),
                title: 'Investments',
                amount: 'Rp 6.100.000',
                trend: '15% from last month',
                isPositive: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _metricCard({
    required Color accentColor,
    required String title,
    required String amount,
    required String trend,
    required bool isPositive,
  }) {
    return Container(
      height: 90,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.8),
          width: 0.8,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120B2B16),
            blurRadius: 18,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Vertical Accent Bar
          Container(
            width: 4.5,
            height: 48,
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(80),
            ),
          ),
          const SizedBox(width: 12),
          // Texts
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: accentColor,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  amount,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0B2B16),
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Icon(
                      Icons.arrow_upward_rounded,
                      size: 11,
                      color: accentColor,
                    ),
                    const SizedBox(width: 2),
                    Expanded(
                      child: Text(
                        trend,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 9.5,
                          fontWeight: FontWeight.w500,
                          color: accentColor,
                          letterSpacing: -0.01,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================================================================
  // WIDGET: TOTAL GOALS PROGRESS CARD
  // ==================================================================
  Widget _buildTotalGoalsProgressCard(Color forest) {
    const totalTarget = 200000000;
    const currentAchieved = 120000000;
    const progressFactor = currentAchieved / totalTarget;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.8),
          width: 0.8,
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
          // Target Icon & Title
          Row(
            children: [
              const Icon(
                Icons.adjust_rounded,
                size: 18,
                color: Color(0xFF0B2B16),
              ),
              const SizedBox(width: 8),
              Text(
                'Total Goals Progress',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: forest,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Big Amount
          Text(
            'Rp ${formatRupiah(currentAchieved.toString())}',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: forest,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'of Rp ${formatRupiah(totalTarget.toString())}',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF888888),
            ),
          ),

          const SizedBox(height: 14),

          // Progress Bar with Percentage
          Row(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFC6D5).withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(100),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: progressFactor,
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: const Color(0xFF3F7D4A),
                          borderRadius: BorderRadius.circular(100),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                '60%',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF3F7D4A),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Target Date & Remaining Time
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Target: Dec 2028',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF888888),
                ),
              ),
              Text(
                '1y 3m left',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF888888),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==================================================================
  // WIDGET: EXPENSE BREAKDOWN CARD
  // ==================================================================
  Widget _buildExpenseBreakdownCard(Color forest) {
    final categories = [
      {
        'name': 'Food & Dining',
        'percent': '28%',
        'amount': 'Rp 2.324.000',
        'color': const Color(0xFFFFA0DC),
      },
      {
        'name': 'Transportation',
        'percent': '18%',
        'amount': 'Rp 1.494.000',
        'color': const Color(0xFFFF7E80),
      },
      {
        'name': 'Shopping',
        'percent': '15%',
        'amount': 'Rp 1.245.000',
        'color': const Color(0xFFFDA97C),
      },
      {
        'name': 'Bills & Utilities',
        'percent': '12%',
        'amount': 'Rp 996.000',
        'color': const Color(0xFFFFE591),
      },
      {
        'name': 'Entertainment',
        'percent': '8%',
        'amount': 'Rp 664.000',
        'color': const Color(0xFFD6BEFF),
      },
      {
        'name': 'Others',
        'percent': '19%',
        'amount': 'Rp 1.577.000',
        'color': const Color(0xFFB8B8B8),
      },
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.8),
          width: 0.8,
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
          // Header: Title & Dropdown Filter
          Row(
            children: [
              Text(
                'Expense',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: forest,
                ),
              ),
              const Spacer(),
              PopupMenuButton<String>(
                initialValue: _selectedPeriod,
                onSelected: (val) => setState(() => _selectedPeriod = val),
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Text(
                      _selectedPeriod,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF919191),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: Color(0xFF919191),
                    ),
                  ],
                ),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'This Month',
                    child: Text('This Month'),
                  ),
                  const PopupMenuItem(
                    value: 'Last Month',
                    child: Text('Last Month'),
                  ),
                  const PopupMenuItem(
                    value: 'This Year',
                    child: Text('This Year'),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Category List
          ...categories.map((cat) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  // Dot
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: cat['color'] as Color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Category Name
                  Expanded(
                    child: Text(
                      cat['name'] as String,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  // Percentage
                  SizedBox(
                    width: 45,
                    child: Text(
                      cat['percent'] as String,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  // Amount
                  SizedBox(
                    width: 100,
                    child: Text(
                      cat['amount'] as String,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ==================================================================
  // WIDGET: FLOATING BOTTOM NAVIGATION BAR
  // ==================================================================
  Widget _buildFloatingBottomNav(Color forest) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(34),
            boxShadow: const [
              BoxShadow(
                color: Color(0x18063B20),
                blurRadius: 28,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // 0: Home
              _navIconButton(
                index: 0,
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
                forest: forest,
              ),

              // 1: Book / Wallet
              _navIconButton(
                index: 1,
                icon: Icons.book_outlined,
                activeIcon: Icons.book_rounded,
                forest: forest,
              ),

              // 2: Center Pink FAB with ✦
              GestureDetector(
                onTap: () => setState(() => selectedIndex = 2),
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE6EB),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFFF788D).withValues(alpha: 0.5),
                      width: 1.5,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x25FF788D),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    '✦',
                    style: TextStyle(
                      color: Color(0xFFFF788D),
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                    ),
                  ),
                ),
              ),

              // 3: Goals (Target Bullseye)
              _navIconButton(
                index: 3,
                icon: Icons.adjust_rounded,
                activeIcon: Icons.adjust_rounded,
                forest: forest,
              ),

              // 4: Paperclip / Profile
              _navIconButton(
                index: 4,
                icon: Icons.attach_file_rounded,
                activeIcon: Icons.attach_file_rounded,
                forest: forest,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navIconButton({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required Color forest,
  }) {
    final isSelected = selectedIndex == index;
    return GestureDetector(
      onTap: () => setState(() => selectedIndex = index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 48,
        height: 48,
        child: Icon(
          isSelected ? activeIcon : icon,
          size: 24,
          color: isSelected ? forest : const Color(0xFF9AA49D),
        ),
      ),
    );
  }

  // ==================================================================
  // DRAWER NAVIGATION
  // ==================================================================
  Widget _navigationDrawer(Color forest, String displayName) {
    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 16, 16),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(
                      color: Color(0xFF0B2B16),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      '✦',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Celengance',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0B2B16),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.dashboard_outlined),
              title: const Text('Dashboard'),
              selected: selectedIndex == 0,
              onTap: () {
                setState(() => selectedIndex = 0);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.track_changes_outlined),
              title: const Text('Financial Goals'),
              selected: selectedIndex == 3,
              onTap: () {
                setState(() => selectedIndex = 3);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: const Text('Transactions'),
              selected: selectedIndex == 1,
              onTap: () {
                setState(() => selectedIndex = 1);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.auto_awesome_rounded),
              title: const Text('AI Insight'),
              selected: selectedIndex == 2,
              onTap: () {
                setState(() => selectedIndex = 2);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_outline_rounded),
              title: const Text('Profile'),
              selected: selectedIndex == 4,
              onTap: () {
                setState(() => selectedIndex = 4);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ====================================================================
// SUB-SCREEN: PROFILE DETAILS (Tab 4)
// ====================================================================
class _ProfileScreen extends StatelessWidget {
  final String name;
  final String income;
  final String daily;
  final VoidCallback onOpenMenu;

  const _ProfileScreen({
    required this.name,
    required this.income,
    required this.daily,
    required this.onOpenMenu,
  });

  @override
  Widget build(BuildContext context) {
    const forest = Color(0xFF0B2B16);
    final initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'A';

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        children: [
          Center(
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFFFDE8ED),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFF75D80), width: 2.0),
              ),
              alignment: Alignment.center,
              child: Text(
                initial,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFF75D80),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: forest,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Personal Account',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: Color(0xFF8A958E),
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE8EEE9)),
            ),
            child: Column(
              children: [
                _profileRow('Monthly Income', 'Rp ${formatRupiah(income)}'),
                const Divider(height: 20),
                _profileRow('Daily Expense', 'Rp ${formatRupiah(daily)}'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            color: Color(0xFF718077),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0B2B16),
          ),
        ),
      ],
    );
  }
}

// ====================================================================
// SUB-SCREEN: AI INSIGHT TAB (Tab 2)
// ====================================================================
class _AiInsightTab extends StatelessWidget {
  final String? summary;
  final String? goalAnalysis;
  final List<String> recommendations;
  final List<Map<String, dynamic>> advice;
  final Map<String, dynamic>? allocation;
  final Map<String, dynamic>? financialHealth;
  final Map<String, dynamic>? personality;
  final bool isDemo;
  final bool isLoading;
  final String? error;
  final VoidCallback onRefresh;
  final VoidCallback onOpenMenu;

  const _AiInsightTab({
    required this.summary,
    required this.goalAnalysis,
    required this.recommendations,
    required this.advice,
    required this.allocation,
    required this.financialHealth,
    required this.personality,
    required this.isDemo,
    required this.isLoading,
    required this.error,
    required this.onRefresh,
    required this.onOpenMenu,
  });

  @override
  Widget build(BuildContext context) {
    const forest = Color(0xFF0B2B16);
    const pink = Color(0xFFF75D80);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        children: [
          Row(
            children: [
              const Text(
                '✦ AI Insight',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: forest,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: isLoading ? null : onRefresh,
                icon: isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded, color: forest),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: isDemo
                ? null
                : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const FinanceChatScreen(),
                      ),
                    );
                  },
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            label: Text(
              isDemo
                  ? 'Login to use Finance Assistant'
                  : 'Ask Finance Assistant',
            ),
          ),
          if (isDemo) ...[
            const SizedBox(height: 12),
            const _AiStatusNotice(
              message: 'Kamu sedang memakai mode Demo. Login dengan akun agar insight dan chat AI terhubung ke backend.',
            ),
          ],
          if (!isDemo && error != null) ...[
            const SizedBox(height: 12),
            _AiStatusNotice(message: error!),
          ],
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFFFEEF2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded, color: pink, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Financial Analysis',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF6E2638),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  summary ??
                      (isDemo
                          ? 'Insight AI tidak tersedia di mode Demo.'
                          : isLoading
                          ? 'Memuat insight keuangan...'
                          : 'Belum ada insight AI. Coba muat ulang.'),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    height: 1.5,
                    color: Color(0xFF526259),
                  ),
                ),
              ],
            ),
          ),
          if (recommendations.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Recommendations',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: forest,
              ),
            ),
            const SizedBox(height: 10),
            ...recommendations.map(
              (rec) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF3F7D4A),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        rec,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          color: Color(0xFF435249),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (allocation != null) ...[
            const SizedBox(height: 16),
            _SimpleInfoCard(
              title: 'Monthly Allocation',
              icon: Icons.pie_chart_outline_rounded,
              children: [
                _AllocationRow(label: 'Needs', value: allocation!['needs']),
                _AllocationRow(label: 'Savings', value: allocation!['savings']),
                _AllocationRow(label: 'Invest', value: allocation!['invest']),
              ],
            ),
          ],
          if (financialHealth != null) ...[
            const SizedBox(height: 16),
            _SimpleInfoCard(
              title: 'Financial Health',
              icon: Icons.health_and_safety_outlined,
              children: [
                Text(
                  '${financialHealth!['category'] ?? '-'} - '
                  'Score ${financialHealth!['score'] ?? '-'}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: forest,
                  ),
                ),
                if (goalAnalysis != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    goalAnalysis!,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: Color(0xFF526259),
                    ),
                  ),
                ],
              ],
            ),
          ],
          if (personality != null) ...[
            const SizedBox(height: 16),
            _SimpleInfoCard(
              title: 'Financial Personality',
              icon: Icons.psychology_alt_outlined,
              children: [
                Text(
                  '${personality!['personality'] ?? '-'} '
                  '(${personality!['score'] ?? '-'})',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: forest,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  personality!['insight']?.toString() ??
                      'Belum ada insight kepribadian keuangan.',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Color(0xFF526259),
                  ),
                ),
              ],
            ),
          ],
          if (advice.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Advice',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: forest,
              ),
            ),
            const SizedBox(height: 10),
            ...advice.map((item) {
              final title = item['title']?.toString();
              final message = item['message']?.toString();
              if (title == null && message == null) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _SimpleInfoCard(
                  title: title ?? 'Financial Advice',
                  icon: Icons.tips_and_updates_outlined,
                  children: [
                    Text(
                      message ?? '',
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: Color(0xFF526259),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _SimpleInfoCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SimpleInfoCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5EAE6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: const Color(0xFF0B2B16)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0B2B16),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _AiStatusNotice extends StatelessWidget {
  final String message;

  const _AiStatusNotice({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6E5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF0D89F)),
      ),
      child: Text(
        message,
        style: const TextStyle(
          fontSize: 13,
          height: 1.4,
          color: Color(0xFF70541B),
        ),
      ),
    );
  }
}

class _AllocationRow extends StatelessWidget {
  final String label;
  final dynamic value;

  const _AllocationRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final allocation = value is Map
        ? Map<String, dynamic>.from(value as Map)
        : <String, dynamic>{};
    final percentage = allocation['percentage'] ?? 0;
    final amount = num.tryParse(allocation['amount']?.toString() ?? '') ?? 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            '$percentage%  -  Rp ${amount.toStringAsFixed(amount == amount.roundToDouble() ? 0 : 2)}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
