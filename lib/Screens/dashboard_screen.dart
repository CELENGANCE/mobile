import 'dart:ui';

import '../theme/app_background.dart';
import '../theme/app_colors.dart';

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../providers/app_providers.dart';
import '../services/api_service.dart';
import '../widgets/celengance_header.dart';
import 'goals_screen.dart';
import 'terms_dialog.dart';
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
  final Map<String, dynamic>? initialAiAdvice;

  const DashboardScreen({
    super.key,
    required this.name,
    required this.goal,
    required this.price,
    required this.duration,
    required this.income,
    required this.daily,
    this.autoAnalyzeWithAI = true,
    this.initialAiAdvice,
  });

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int selectedIndex = 0;
  bool _isBalanceVisible = true;
  bool _isAiLoading = false;
  String? _aiSummary;
  String? _aiHabitAnalysis;
  String? _aiGoalAnalysis;
  String? _aiError;
  List<String> _aiRecommendations = [];
  List<Map<String, dynamic>> _aiAdvice = [];
  Map<String, dynamic>? _aiAllocation;
  Map<String, dynamic>? _financialHealth;
  Map<String, dynamic>? _personality;
  Map<String, int>? _transactionSummary;
  Map<String, dynamic>? _financialProfile;
  bool _isFinancialProfileLoading = true;
  String? _financialProfileError;

  String get name => widget.name;
  String get goal => widget.goal;
  String get price => widget.price;
  String get duration => widget.duration;
  String get income => widget.income;
  String get daily => widget.daily;
  String get _greeting {
    final hour = DateTime.now().hour;

    if (hour < 12) {
      return 'Good morning';
    } else if (hour < 18) {
      return 'Good afternoon';
    } else {
      return 'Good evening';
    }
  }

  @override
  void initState() {
    super.initState();
    _applyInitialAiAdvice();
    _loadTransactionSummary();
    _loadFinancialProfile();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (widget.autoAnalyzeWithAI) {
        if (widget.initialAiAdvice == null) {
          _loadAiAnalysis();
        } else {
          _loadAdditionalAiData();
        }
      }
    });
  }

  void _applyInitialAiAdvice() {
    final advice = widget.initialAiAdvice;
    if (advice == null) return;

    final allocation = advice['ai_allocation'];

    if (allocation is Map) {
      _aiAllocation = Map<String, dynamic>.from(allocation);
    }

    final adviceList = advice['advice'];

    if (adviceList is List) {
      _aiAdvice = adviceList
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }

    final result = _decodeAiInsights(advice['ai_insights']);

    if (result is Map) {
      _aiSummary = result['summary']?.toString();
      _aiHabitAnalysis = result['habit_analysis']?.toString();
      _aiGoalAnalysis = result['goal_analysis']?.toString();

      final recommendations = result['recommendations'];

      if (recommendations is List) {
        _aiRecommendations = recommendations
            .map((item) => item.toString())
            .toList();
      }
    } else if (advice['ai_insights'] is String) {
      _aiSummary = advice['ai_insights'] as String;
    }

    _aiError = advice['ai_error']?.toString();
  }

  Future<void> _loadAdditionalAiData() async {
    Map<String, dynamic>? health;
    Map<String, dynamic>? personality;

    try {
      final healthResponse = await ApiService.getFinancialHealth();

      if (healthResponse['data'] is Map) {
        health = Map<String, dynamic>.from(healthResponse['data'] as Map);
      }
    } catch (error) {
      debugPrint('Financial Health error: $error');
    }

    try {
      final personalityResponse = await ApiService.getPersonalityAnalysis();

      if (personalityResponse['data'] is Map) {
        personality = Map<String, dynamic>.from(
          personalityResponse['data'] as Map,
        );
      }
    } catch (error) {
      debugPrint('Financial Personality error: $error');
    }

    if (!mounted) return;

    setState(() {
      _financialHealth = health;
      _personality = personality;
    });
  }

  dynamic _decodeAiInsights(dynamic value) {
    if (value is! String) return value;
    try {
      return jsonDecode(value);
    } on FormatException {
      return value;
    }
  }

  Future<void> _loadFinancialProfile() async {
    setState(() {
      _isFinancialProfileLoading = true;
      _financialProfileError = null;
    });

    try {
      final profile = await ApiService.getFinancialProfile();
      if (!mounted) return;
      setState(() {
        _financialProfile = profile;
        _isFinancialProfileLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _financialProfileError = error.toString().replaceFirst(
          'Exception: ',
          '',
        );
        _isFinancialProfileLoading = false;
      });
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

  Future<void> _refreshFinancialData() async {
    try {
      await Future.wait([
        ref.read(transactionsProvider.notifier).loadFromApi(),
        ref.read(goalsProvider.notifier).loadFromApi(),
      ]);
      await _loadTransactionSummary();
    } catch (exception) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(exception.toString().replaceFirst('Exception: ', '')),
        ),
      );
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

      final allocation = responseData['ai_allocation'];
      final advice = responseData['advice'];
      final rawResult = responseData['ai_insights'];
      final result = _decodeAiInsights(rawResult);

      Map<String, dynamic>? health;
      Map<String, dynamic>? personality;

      final additionalErrors = <String>[];
      final aiError = responseData['ai_error']?.toString();

      if (aiError != null && aiError.isNotEmpty) {
        additionalErrors.add(aiError);
      }

      try {
        final healthResponse = await ApiService.getFinancialHealth();

        if (healthResponse['data'] is Map) {
          health = Map<String, dynamic>.from(healthResponse['data'] as Map);
        }
      } catch (error) {
        additionalErrors.add('Financial health: $error');
      }

      try {
        final personalityResponse = await ApiService.getPersonalityAnalysis();

        if (personalityResponse['data'] is Map) {
          personality = Map<String, dynamic>.from(
            personalityResponse['data'] as Map,
          );
        }
      } catch (error) {
        additionalErrors.add('Personality: $error');
      }

      if (!mounted) return;

      setState(() {
        if (result is Map) {
          _aiSummary = result['summary']?.toString();
          _aiHabitAnalysis = result['habit_analysis']?.toString();
          _aiGoalAnalysis = result['goal_analysis']?.toString();

          final recs = result['recommendations'];

          if (recs is List) {
            _aiRecommendations = recs.map((item) => item.toString()).toList();
          }
        } else if (rawResult is String) {
          _aiSummary = rawResult;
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

        _aiError = additionalErrors.isEmpty
            ? null
            : additionalErrors.join('\n');
      });

      if (allocation is Map && mounted) {
        await ref.read(goalsProvider.notifier).loadFromApi();
      }
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _aiError = error.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isAiLoading = false);
      }
    }
  }

  int _allocationAmount(String bucket) {
    final value = _aiAllocation?[bucket];
    if (value is! Map) return 0;
    final amount = value['amount'];
    return amount is num ? amount.round() : int.tryParse('$amount') ?? 0;
  }

  int _allocationPercentage(String bucket) {
    final value = _aiAllocation?[bucket];
    if (value is! Map) return 0;
    final percentage = value['percentage'];
    return percentage is num
        ? percentage.round()
        : int.tryParse('$percentage') ?? 0;
  }

  String _allocationPeriod() {
    final month = _aiAllocation?['month'];
    final year = _aiAllocation?['year'];
    if (month == null || year == null) return 'Bulanan';
    return '$month/$year';
  }

  @override
  Widget build(BuildContext context) {
    const forest = AppColors.primary;
    const mint = AppColors.background;
    final authState = ref.watch(authProvider);
    final displayName = authState.name?.isNotEmpty == true
        ? authState.name!
        : (widget.name.isNotEmpty ? widget.name : 'Amril');

    final transactions = ref.watch(transactionsProvider);
    final goals = ref.watch(goalsProvider);

    ref.listen(transactionsProvider, (previous, next) {
      if (previous != null && previous != next) {
        _loadTransactionSummary();
      }
    });
    final transactionIncome = transactions
        .where((item) => item.type == 'income')
        .fold<int>(0, (sum, item) => sum + item.amount);
    final transactionExpense = transactions
        .where((item) => item.type == 'expense')
        .fold<int>(0, (sum, item) => sum + item.amount);
    final incomeValue = _transactionSummary?['income'] ?? transactionIncome;
    final behaviorIncome = num.tryParse(
      _financialProfile?['income']?.toString() ?? '',
    )?.round();
    final expense = _transactionSummary?['expense'] ?? transactionExpense;
    final remaining =
        _transactionSummary?['balance'] ?? (incomeValue - expense);

    return Scaffold(
      backgroundColor: mint,
      extendBody: true,
      body: AppBackground(
        child: IndexedStack(
          index: selectedIndex,
          children: [
            RefreshIndicator(
              onRefresh: _refreshFinancialData,
              child: CustomScrollView(
                slivers: [
                  CelenganceSliverHeader(
                    name: displayName,
                    backgroundColor: Colors.transparent,
                    onAvatarTap: () {
                      setState(() {
                        selectedIndex = 4;
                      });
                    },
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        const SizedBox(height: 6),

                        Text(
                          DateFormat(
                            'EEEE, dd MMMM yyyy',
                            'en_US',
                          ).format(DateTime.now()),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF68756D),
                            fontWeight: FontWeight.w400,
                          ),
                        ),

                        const SizedBox(height: 8),

                        Text(
                          '$_greeting, $displayName!',
                          style: const TextStyle(
                            fontSize: 26,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.7,
                            height: 1.25,
                          ),
                        ),

                        const SizedBox(height: 6),

                        const Text(
                          "Here's your financial overview today.",
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF68756D),
                            height: 1.5,
                          ),
                        ),

                        const SizedBox(height: 16),

                        const SizedBox(height: 13),
                        _balanceCard(forest, remaining),
                        const SizedBox(height: 14),
                        _healthCard(forest),
                        const SizedBox(height: 14),
                        _insightCard(),
                        const SizedBox(height: 9),
                        _allocationCard(),
                        const SizedBox(height: 12),
                        GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          mainAxisExtent: 96,
                          padding: EdgeInsets.zero,
                          children: [
                            _metric(
                              'Monthly Income',
                              'Rp ${formatRupiah((behaviorIncome ?? incomeValue).toString())}',
                              Icons.arrow_downward_rounded,
                              AppColors.mint,
                              AppColors.emerald,
                            ),

                            _metric(
                              'Monthly Expenses',
                              'Rp ${formatRupiah(expense.toString())}',
                              Icons.arrow_upward_rounded,
                              const Color(0xFFFFE4EA),
                              const Color(0xFFB74562),
                            ),

                            _metric(
                              'AI Savings',
                              'Rp ${formatRupiah(_allocationAmount('savings').toString())}',
                              Icons.savings_outlined,
                              AppColors.mint,
                              AppColors.emerald,
                            ),

                            _metric(
                              'AI Invest',
                              'Rp ${formatRupiah(_allocationAmount('invest').toString())}',
                              Icons.trending_up_rounded,
                              const Color(0xFFFFE4EA),
                              const Color(0xFFB74562),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        _goalCard(forest, goals, displayName),

                        const SizedBox(height: 16),

                        _expenseCard(transactions),
                      ]),
                    ),
                  ),
                ],
              ),
            ),

            TransactionScreen(name: displayName),

            GoalsScreen(
              name: displayName,
              goal: goal,
              price: price,
              duration: duration,
              income: income,
            ),

            _AiInsightTab(
              name: displayName,
              summary: _aiSummary,
              habitAnalysis: _aiHabitAnalysis,
              goalAnalysis: _aiGoalAnalysis,
              recommendations: _aiRecommendations,
              financialHealth: _financialHealth,
              personality: _personality,
              advice: _aiAdvice,
              isLoading: _isAiLoading,
              error: _aiError,
              onRefresh: _loadAiAnalysis,
            ),

            _ProfileScreen(
              name: displayName,
              income: incomeValue,
              expense: expense,
              financialProfile: _financialProfile,
              isFinancialProfileLoading: _isFinancialProfileLoading,
              financialProfileError: _financialProfileError,
              onRetryFinancialProfile: _loadFinancialProfile,
              onFinancialProfileUpdated: (profile) {
                setState(() => _financialProfile = profile);
              },
            ),
          ],
        ),
      ),

      bottomNavigationBar: _buildBottomNavigation(forest),
    );
  }

  Widget _bottomNavigationItem({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required int index,
    required Color forest,
  }) {
    final isSelected = selectedIndex == index;

    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        child: Tooltip(
          message: label,

          child: GestureDetector(
            behavior: HitTestBehavior.opaque,

            onTap: () {
              setState(() {
                selectedIndex = index;
              });
            },

            child: SizedBox(
              height: 56,

              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,

                  width: 42,
                  height: 42,

                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.mint.withValues(alpha: 0.65)
                        : Colors.transparent,

                    shape: BoxShape.circle,
                  ),

                  child: Icon(
                    isSelected ? activeIcon : icon,
                    size: 24,
                    color: forest,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigation(Color forest) {
    return SafeArea(
      top: false,

      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),

        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),

            boxShadow: const [
              BoxShadow(
                color: Color(0x140C3C31),
                blurRadius: 20,
                offset: Offset(0, 5),
              ),
            ],
          ),

          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),

            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),

              child: Container(
                height: 62,

                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.50),

                  borderRadius: BorderRadius.circular(32),

                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.40),
                    width: 1,
                  ),
                ),

                child: Row(
                  children: [
                    // HOME
                    _bottomNavigationItem(
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home_rounded,
                      label: 'Home',
                      index: 0,
                      forest: forest,
                    ),

                    // GOALS
                    _bottomNavigationItem(
                      icon: Icons.track_changes_outlined,
                      activeIcon: Icons.track_changes_rounded,
                      label: 'Goals',
                      index: 2,
                      forest: forest,
                    ),

                    // CENTER AI BUTTON
                    Expanded(
                      child: Center(
                        child: Tooltip(
                          message: 'AI Insight',

                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                selectedIndex = 3;
                              });
                            },

                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),

                              curve: Curves.easeOutCubic,

                              width: 52,
                              height: 52,

                              decoration: BoxDecoration(
                                color: selectedIndex == 3
                                    ? AppColors.softPink
                                    : const Color(0xFFFCE5EB),

                                shape: BoxShape.circle,

                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x20FD819D),
                                    blurRadius: 12,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),

                              child: const Icon(
                                Icons.auto_awesome_rounded,
                                color: AppColors.pink,
                                size: 28,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // TRANSACTIONS
                    _bottomNavigationItem(
                      icon: Icons.book_outlined,
                      activeIcon: Icons.book_rounded,
                      label: 'Transactions',
                      index: 1,
                      forest: forest,
                    ),

                    // PROFILE
                    _bottomNavigationItem(
                      icon: Icons.person_outline_rounded,
                      activeIcon: Icons.person_rounded,
                      label: 'Profile',
                      index: 4,
                      forest: forest,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _balanceCard(Color forest, int remaining) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [forest, AppColors.emerald],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),

        borderRadius: BorderRadius.circular(22),

        boxShadow: const [
          BoxShadow(
            color: Color(0x180C3C31),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // BALANCE HEADER
          Row(
            children: [
              Container(
                width: 38,
                height: 38,

                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),

                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: AppColors.mint,
                  size: 21,
                ),
              ),

              const SizedBox(width: 10),

              const Expanded(
                child: Text(
                  'Total Balance',
                  style: TextStyle(
                    color: AppColors.mint,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

              // HIDE / SHOW BALANCE
              IconButton(
                tooltip: _isBalanceVisible ? 'Hide balance' : 'Show balance',

                onPressed: () {
                  setState(() {
                    _isBalanceVisible = !_isBalanceVisible;
                  });
                },

                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.1),
                ),

                icon: Icon(
                  _isBalanceVisible
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,

                  color: Colors.white,
                  size: 19,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // BALANCE AMOUNT
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,

            child: Text(
              _isBalanceVisible
                  ? 'Rp ${formatRupiah(remaining.toString())}'
                  : 'Rp ••••••••',

              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: -0.8,
              ),
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Your available balance',
            style: TextStyle(
              color: AppColors.mint,
              fontSize: 12,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _healthCard(Color forest) {
    final rawScore = _financialHealth?['score'];

    final score = double.tryParse(rawScore?.toString() ?? '');

    final progress = ((score ?? 0) / 100).clamp(0.0, 1.0).toDouble();

    final category =
        _financialHealth?['category']?.toString() ??
        (_isAiLoading ? 'Loading...' : 'Unavailable');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),

        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),

        boxShadow: const [
          BoxShadow(
            color: Color(0x080C3C31),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),

      child: Column(
        children: [
          Row(
            children: [
              // HEALTH ICON
              Container(
                width: 42,
                height: 42,

                decoration: BoxDecoration(
                  color: AppColors.softPink.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(13),
                ),

                child: const Icon(
                  Icons.favorite_border_rounded,
                  color: Color(0xFFB74562),
                  size: 22,
                ),
              ),

              const SizedBox(width: 12),

              // HEALTH LABEL
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Financial Health',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      category,
                      style: const TextStyle(
                        color: Color(0xFF68756D),
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // HEALTH SCORE
              Text(
                score == null ? '--' : score.toStringAsFixed(0),

                style: TextStyle(
                  color: forest,
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                ),
              ),

              const Text(
                ' / 100',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
              ),
            ],
          ),

          // HEALTH PROGRESS
          if (score != null) ...[
            const SizedBox(height: 16),

            ClipRRect(
              borderRadius: BorderRadius.circular(10),

              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                color: AppColors.emerald,
                backgroundColor: AppColors.mint.withValues(alpha: 0.5),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _insightCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: AppColors.softPink.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(20),

        border: Border.all(color: AppColors.pink.withValues(alpha: 0.15)),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // AI HEADER
          Row(
            children: [
              Container(
                width: 38,
                height: 38,

                decoration: BoxDecoration(
                  color: AppColors.pink.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),

                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Color(0xFFB74562),
                  size: 21,
                ),
              ),

              const SizedBox(width: 10),

              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PERSONALIZED INSIGHT',
                      style: TextStyle(
                        color: Color(0xFFB74562),
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),

                    SizedBox(height: 4),

                    Text(
                      'AI Financial Insight',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),

              // REFRESH AI ANALYSIS
              IconButton(
                tooltip: 'Refresh analysis',
                onPressed: _isAiLoading ? null : _loadAiAnalysis,

                icon: _isAiLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFFB74562),
                        ),
                      )
                    : const Icon(
                        Icons.refresh_rounded,
                        color: Color(0xFFB74562),
                        size: 21,
                      ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // AI CONTENT
          if (_isAiLoading && _aiSummary == null)
            const LinearProgressIndicator(minHeight: 3, color: AppColors.pink)
          else if (_aiError != null)
            const Text(
              'Unable to complete all financial insights. '
              'Please try refreshing the analysis.',
              style: TextStyle(
                color: Color(0xFF914050),
                fontSize: 12,
                height: 1.6,
              ),
            )
          else
            Text(
              _aiSummary ??
                  'Your personalized financial insights '
                      'will appear here.',

              maxLines: 4,
              overflow: TextOverflow.ellipsis,

              style: const TextStyle(
                color: Color(0xFF633C47),
                fontSize: 13,
                height: 1.6,
              ),
            ),

          const SizedBox(height: 12),

          Divider(color: AppColors.pink.withValues(alpha: 0.2), height: 1),

          const SizedBox(height: 6),

          // OPEN AI INSIGHT TAB
          Align(
            alignment: Alignment.centerRight,

            child: TextButton(
              onPressed: () {
                setState(() {
                  selectedIndex = 3;
                });
              },

              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFB74562),
              ),

              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'View Full Insight',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),

                  SizedBox(width: 6),

                  Icon(Icons.arrow_forward_rounded, size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(
    String label,
    String value,
    IconData icon,
    Color tint,
    Color color,
  ) {
    final isExpense = label == 'Monthly Expenses';
    final isIncome = label == 'Monthly Income';
    final isSavings = label == 'AI Savings';

    final accentColor = isExpense
        ? const Color(0xFFF57591)
        : isIncome
        ? const Color(0xFF29AD4C)
        : const Color(0xFF3D794D);

    final displayLabel = isSavings
        ? 'Monthly Savings'
        : label == 'AI Invest'
        ? 'Investments'
        : label;

    final description = isIncome
        ? 'Total income'
        : isExpense
        ? 'Total expenses'
        : isSavings
        ? 'AI suggested savings'
        : 'AI suggested allocation';

    return Container(
      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),

        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0C3C31),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),

      child: Row(
        children: [
          // VERTICAL ACCENT LINE
          Container(
            width: 4,
            height: 54,

            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(10),
            ),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                // LABEL
                Text(
                  displayLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,

                  style: TextStyle(
                    color: accentColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 5),

                // AMOUNT
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,

                  child: Text(
                    value,

                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),

                const SizedBox(height: 5),

                // DESCRIPTION
                Text(
                  description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,

                  style: TextStyle(
                    color: accentColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _allocationCard() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: const Color(0xFFE4EAE5)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.pie_chart_outline_rounded,
              color: Color(0xFF0A280F),
              size: 16,
            ),
            const SizedBox(width: 7),
            const Expanded(
              child: Text(
                'AI Budget Allocation',
                style: TextStyle(
                  fontSize: 11,
                  color: Color(0xFF26372D),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              _allocationPeriod(),
              style: const TextStyle(fontSize: 9, color: Color(0xFF7E8B82)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_aiAllocation == null)
          Text(
            _isAiLoading
                ? 'AI sedang membagi anggaran...'
                : 'Alokasi belum tersedia',
            style: const TextStyle(fontSize: 10, color: Color(0xFF7E8B82)),
          )
        else ...[
          _allocationRow(
            'Needs',
            'needs',
            Icons.home_outlined,
            const Color(0xFF4B8060),
          ),
          const SizedBox(height: 9),
          _allocationRow(
            'Savings',
            'savings',
            Icons.savings_outlined,
            const Color(0xFF3B8C68),
          ),
          const SizedBox(height: 9),
          _allocationRow(
            'Invest',
            'invest',
            Icons.trending_up_rounded,
            const Color(0xFFD16E83),
          ),
        ],
      ],
    ),
  );

  Widget _allocationRow(
    String label,
    String bucket,
    IconData icon,
    Color color,
  ) => Row(
    children: [
      Icon(icon, color: color, size: 16),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          '$label  ${_allocationPercentage(bucket)}%',
          style: const TextStyle(
            fontSize: 10,
            color: Color(0xFF435249),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      Text(
        'Rp${formatRupiah(_allocationAmount(bucket).toString())}',
        style: TextStyle(
          fontSize: 10,
          color: color,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );

  Widget _expenseCard(List<TransactionItem> transactions) {
    final expenses = transactions.where((item) => item.type == 'expense');

    final Map<String, int> categoryTotals = {};

    for (final item in expenses) {
      final category = item.category.trim().isEmpty
          ? 'Others'
          : item.category.trim();

      categoryTotals.update(
        category,
        (value) => value + item.amount,
        ifAbsent: () => item.amount,
      );
    }

    final total = categoryTotals.values.fold<int>(
      0,
      (sum, amount) => sum + amount,
    );

    const categoryColors = [
      Color(0xFFF59BCD),
      Color(0xFFFD819D),
      Color(0xFFFFA77B),
      Color(0xFFFBE38D),
      Color(0xFFD1BCF5),
      Color(0xFFB4B8B5),
    ];

    final entries = categoryTotals.entries.toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.4)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080C3C31),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // HEADER
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Expense',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    selectedIndex = 1;
                  });
                },
                child: const Text(
                  'View All',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // EMPTY STATE
          if (entries.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'No expenses recorded yet.',
                  style: TextStyle(color: Color(0xFF68756D), fontSize: 13),
                ),
              ),
            )
          else
            // CATEGORY LIST
            for (int i = 0; i < entries.length; i++)
              Padding(
                padding: EdgeInsets.only(
                  bottom: i == entries.length - 1 ? 4 : 20,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: categoryColors[i % categoryColors.length],
                        shape: BoxShape.circle,
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      flex: 5,
                      child: Text(
                        entries[i].key,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),

                    Expanded(
                      flex: 2,
                      child: Text(
                        total == 0
                            ? '0%'
                            : '${(entries[i].value / total * 100).toStringAsFixed(0)}%',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12,
                        ),
                      ),
                    ),

                    const SizedBox(width: 8),

                    Expanded(
                      flex: 4,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          'Rp ${formatRupiah(entries[i].value.toString())}',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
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

  Widget _goalCard(Color forest, List<GoalItem> goals, String userName) {
    final saved = goals.fold<int>(
      0,
      (total, goal) => total + goal.currentAmount,
    );

    final target = goals.fold<int>(
      0,
      (total, goal) => total + goal.targetAmount,
    );

    final progress = target == 0
        ? 0.0
        : (saved / target).clamp(0.0, 1.0).toDouble();

    final completedGoals = goals
        .where(
          (goal) =>
              goal.targetAmount > 0 && goal.currentAmount >= goal.targetAmount,
        )
        .length;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),

      child: InkWell(
        borderRadius: BorderRadius.circular(20),

        // OPEN GOAL DETAILS
        onTap: goals.isEmpty
            ? null
            : () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => GoalProgressScreen(
                    name: 'Total Goals',
                    userName: userName,
                    target: target,
                    saved: saved,
                    deadline: '',
                  ),
                ),
              ),

        child: Container(
          padding: const EdgeInsets.all(16),

          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),

            border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
          ),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // GOALS HEADER
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,

                    decoration: BoxDecoration(
                      color: AppColors.mint.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(12),
                    ),

                    child: Icon(
                      Icons.track_changes_rounded,
                      color: forest,
                      size: 21,
                    ),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Total Goals Progress',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          goals.isEmpty
                              ? 'No savings goals yet'
                              : '${goals.length} financial goals',

                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF68756D),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // PROGRESS PERCENTAGE
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),

                    decoration: BoxDecoration(
                      color: AppColors.mint.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(10),
                    ),

                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${(progress * 100).toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 12,
                            color: forest,
                            fontWeight: FontWeight.w700,
                          ),
                        ),

                        if (goals.isNotEmpty) ...[
                          const SizedBox(width: 4),

                          Icon(
                            Icons.chevron_right_rounded,
                            color: forest,
                            size: 16,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // SAVED AMOUNT
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,

                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      'Rp ${formatRupiah(saved.toString())}',

                      style: TextStyle(
                        fontSize: 24,
                        color: forest,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.6,
                      ),
                    ),

                    const SizedBox(width: 6),

                    const Text(
                      'saved',
                      style: TextStyle(fontSize: 11, color: Color(0xFF68756D)),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 5),

              Text(
                'of Rp ${formatRupiah(target.toString())} target',

                style: const TextStyle(fontSize: 11, color: Color(0xFF68756D)),
              ),

              const SizedBox(height: 16),

              // PROGRESS BAR
              ClipRRect(
                borderRadius: BorderRadius.circular(10),

                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  color: AppColors.emerald,
                  backgroundColor: AppColors.softPink.withValues(alpha: 0.5),
                ),
              ),

              const SizedBox(height: 14),

              // GOAL INFORMATION
              Row(
                children: [
                  const Icon(
                    Icons.flag_outlined,
                    size: 15,
                    color: Color(0xFF68756D),
                  ),

                  const SizedBox(width: 5),

                  Expanded(
                    child: Text(
                      '${goals.length} total goals',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF68756D),
                      ),
                    ),
                  ),

                  const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 15,
                    color: AppColors.emerald,
                  ),

                  const SizedBox(width: 5),

                  Text(
                    '$completedGoals completed',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF68756D),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ====================================================================
// SUB-SCREEN: PROFILE DETAILS (Tab 4)
// ====================================================================
class _ProfileScreen extends StatefulWidget {
  final String name;
  final int income;
  final int expense;
  final Map<String, dynamic>? financialProfile;
  final bool isFinancialProfileLoading;
  final String? financialProfileError;
  final VoidCallback onRetryFinancialProfile;
  final ValueChanged<Map<String, dynamic>> onFinancialProfileUpdated;

  const _ProfileScreen({
    required this.name,
    required this.income,
    required this.expense,
    required this.financialProfile,
    required this.isFinancialProfileLoading,
    required this.financialProfileError,
    required this.onRetryFinancialProfile,
    required this.onFinancialProfileUpdated,
  });

  @override
  State<_ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<_ProfileScreen> {
  static const Color _forest = Color(0xFF0B2B16);
  static const Color _green = Color(0xFF315D43);
  static const Color _muted = Color(0xFF849087);
  static const Color _border = Color(0xFFE8EDE9);
  static const Color _mint = Color(0xFFEAF3ED);
  static const Color _pink = Color(0xFFF5A2B6);
  static const Color _pinkLight = Color(0xFFFFF0F3);

  // ============================================================
  // EDIT FINANCIAL PROFILE
  // ============================================================

  Future<void> _editFinancialProfile() async {
    final profile = widget.financialProfile ?? {};

    final incomeController = TextEditingController(
      text: _financialAmountInput(profile['income']),
    );

    final dailyExpenseController = TextEditingController(
      text: _financialAmountInput(profile['daily_expense']),
    );

    final biggestExpenseController = TextEditingController(
      text: profile['biggest_expense']?.toString() ?? '',
    );

    final habitController = TextEditingController(
      text: profile['consumption_habit']?.toString() ?? '',
    );

    final formKey = GlobalKey<FormState>();
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
          contentPadding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 18),

          title: const Text(
            'Edit Financial Profile',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: _forest,
              letterSpacing: -0.4,
            ),
          ),

          content: SizedBox(
            width: 340,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _behaviorInput(
                      controller: incomeController,
                      label: 'Monthly Income (Rp)',
                      validator: _validateAmount,
                    ),

                    const SizedBox(height: 13),

                    _behaviorInput(
                      controller: dailyExpenseController,
                      label: 'Daily Expense (Rp)',
                      validator: _validateAmount,
                    ),

                    const SizedBox(height: 13),

                    _behaviorInput(
                      controller: biggestExpenseController,
                      label: 'Biggest Expense',
                      validator: _validateRequiredText,
                      maxLength: 150,
                    ),

                    const SizedBox(height: 13),

                    _behaviorInput(
                      controller: habitController,
                      label: 'Spending Habit',
                      validator: _validateRequiredText,
                      maxLines: 2,
                      maxLength: 255,
                    ),
                  ],
                ),
              ),
            ),
          ),

          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _forest,
                ),
              ),
            ),

            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;

                      setDialogState(() => saving = true);

                      final monthlyIncome = int.parse(incomeController.text);

                      final dailyExpense = int.parse(
                        dailyExpenseController.text,
                      );

                      try {
                        await ApiService.saveOnboarding(
                          income: monthlyIncome.toDouble(),
                          dailyExpense: dailyExpense.toDouble(),
                          biggestExpense: biggestExpenseController.text.trim(),
                          habit: habitController.text.trim(),
                        );

                        if (!mounted || !dialogContext.mounted) return;

                        widget.onFinancialProfileUpdated({
                          'income': monthlyIncome,
                          'daily_expense': dailyExpense,
                          'biggest_expense': biggestExpenseController.text
                              .trim(),
                          'consumption_habit': habitController.text.trim(),
                        });

                        Navigator.pop(dialogContext);

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Financial profile updated successfully.',
                            ),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      } catch (error) {
                        if (!mounted || !dialogContext.mounted) return;

                        setDialogState(() => saving = false);

                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          SnackBar(
                            content: Text(
                              error.toString().replaceFirst('Exception: ', ''),
                            ),
                          ),
                        );
                      }
                    },
              style: FilledButton.styleFrom(
                backgroundColor: _forest,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              child: saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Save Changes',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );

    incomeController.dispose();
    dailyExpenseController.dispose();
    biggestExpenseController.dispose();
    habitController.dispose();
  }

  // ============================================================
  // DATA HELPERS
  // ============================================================

  String _financialAmountInput(dynamic amount) {
    final parsed = num.tryParse(amount?.toString() ?? '');
    return parsed == null ? '' : parsed.round().toString();
  }

  String _financialAmountDisplay(dynamic amount) {
    final parsed = num.tryParse(amount?.toString() ?? '');

    if (parsed == null) return 'Not set';

    return 'Rp ${formatRupiah(parsed.round().toString())}';
  }

  String? _validateAmount(String? value) {
    final amount = int.tryParse(value?.trim() ?? '');

    if (amount == null) return 'Please enter a valid amount.';
    if (amount < 0) return 'Amount cannot be negative.';

    return null;
  }

  String? _validateRequiredText(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required.';
    }

    return null;
  }

  // ============================================================
  // FORM INPUT
  // ============================================================

  Widget _behaviorInput({
    required TextEditingController controller,
    required String label,
    required String? Function(String?) validator,
    int maxLines = 1,
    int? maxLength,
  }) {
    final isAmount = label.contains('(Rp)');

    return TextFormField(
      controller: controller,
      keyboardType: isAmount ? TextInputType.number : TextInputType.text,
      inputFormatters: isAmount
          ? [FilteringTextInputFormatter.digitsOnly]
          : null,
      maxLines: maxLines,
      maxLength: maxLength,
      validator: validator,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: _forest,
      ),
      decoration: InputDecoration(
        labelText: label,
        counterText: '',
        isDense: true,
        labelStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          color: _muted,
        ),
        filled: true,
        fillColor: const Color(0xFFF9FBF9),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: _forest, width: 1.3),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0xFFD95363)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0xFFD95363), width: 1.3),
        ),
      ),
    );
  }

  // ============================================================
  // SECTION HEADER
  // ============================================================

  Widget _sectionHeader(String title, {String? subtitle, Widget? action}) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _forest,
                  letterSpacing: -0.3,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    color: _muted,
                  ),
                ),
              ],
            ],
          ),
        ),
        ?action,
      ],
    );
  }

  // ============================================================
  // PROFILE HEADER
  // ============================================================

  Widget _profileHeader(String displayName, String initial) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0B2B16), Color(0xFF24523A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A0B2B16),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.5),
                width: 1.3,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 27,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),

          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'WELCOME BACK',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 9,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFB9D5C3),
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.4,
                  ),
                ),

                const SizedBox(height: 8),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'FINANCIAL PROFILE',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFDCEBE0),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Icon(
            Icons.account_balance_wallet_outlined,
            color: Color(0xFFB9D5C3),
            size: 23,
          ),
        ],
      ),
    );
  }

  // ============================================================
  // OVERVIEW CARD
  // ============================================================

  Widget _overviewCard({
    required String title,
    required String value,
    required IconData icon,
    required Color tint,
    required Color iconColor,
  }) {
    return Expanded(
      child: Container(
        height: 126,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: _border),
          boxShadow: const [
            BoxShadow(
              color: Color(0x080B2B16),
              blurRadius: 14,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 35,
              height: 35,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: iconColor, size: 18),
            ),

            const Spacer(),

            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: _muted,
              ),
            ),

            const SizedBox(height: 5),

            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: _forest,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // NET BALANCE CARD
  // ============================================================

  Widget _balanceCard(int balance) {
    final isPositive = balance >= 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _forest,
        borderRadius: BorderRadius.circular(19),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.account_balance_outlined,
              color: Colors.white,
              size: 20,
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Net Balance',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    color: Color(0xFFC4D8CA),
                  ),
                ),

                const SizedBox(height: 5),

                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${isPositive ? '' : '-'}Rp ${formatRupiah(balance.abs().toString())}',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Icon(
            isPositive
                ? Icons.trending_up_rounded
                : Icons.trending_down_rounded,
            color: isPositive ? const Color(0xFFB6DCC0) : _pink,
            size: 25,
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BEHAVIOR ROW
  // ============================================================

  Widget _behaviorRow({
    required String title,
    required String value,
    required IconData icon,
    required Color tint,
    required Color iconColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: Color(0xFF68766D),
              ),
            ),
          ),

          const SizedBox(width: 10),

          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: _forest,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // INFORMATION TILE
  // ============================================================

  Widget _informationTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _mint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: _forest, size: 19),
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
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _forest,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 9,
                        color: _muted,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(Icons.chevron_right_rounded, color: _muted, size: 21),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // MAIN PROFILE PAGE
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final accountName = widget.name.trim();

    final displayName = accountName.isEmpty ? 'Celengance Member' : accountName;

    final initial = accountName.isEmpty
        ? 'C'
        : accountName.substring(0, 1).toUpperCase();

    final netBalance = widget.income - widget.expense;

    return Scaffold(
      backgroundColor: Colors.transparent,

      appBar: CelenganceHeader(
        name: widget.name,
        backgroundColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
        children: [
          // PAGE TITLE

          const Text(
            'Financial Profile',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
              letterSpacing: -0.6,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Your financial identity and spending overview.',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 16),

          // PROFILE HEADER
          _profileHeader(displayName, initial),

          const SizedBox(height: 27),

          // FINANCIAL OVERVIEW
          _sectionHeader(
            'Financial Overview',
            subtitle: 'Your current financial activity',
          ),

          const SizedBox(height: 13),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _overviewCard(
                title: 'Monthly Income',
                value: 'Rp ${formatRupiah(widget.income.toString())}',
                icon: Icons.account_balance_wallet_outlined,
                tint: _mint,
                iconColor: _green,
              ),

              const SizedBox(width: 12),

              _overviewCard(
                title: 'Monthly Expenses',
                value: 'Rp ${formatRupiah(widget.expense.toString())}',
                icon: Icons.receipt_long_outlined,
                tint: _pinkLight,
                iconColor: const Color(0xFFC65C70),
              ),
            ],
          ),

          const SizedBox(height: 12),

          _balanceCard(netBalance),

          const SizedBox(height: 29),

          // SPENDING BEHAVIOR
          _sectionHeader(
            'Spending Behavior',
            subtitle: 'Understand your daily financial habits',
            action: TextButton.icon(
              onPressed: _editFinancialProfile,
              icon: const Icon(Icons.edit_outlined, size: 15),
              label: const Text(
                'Edit',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: _forest,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              ),
            ),
          ),

          const SizedBox(height: 13),

          // LOADING
          if (widget.isFinancialProfileLoading)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _border),
              ),
              child: const Center(
                child: CircularProgressIndicator(
                  color: _forest,
                  strokeWidth: 2,
                ),
              ),
            )
          // ERROR
          else if (widget.financialProfileError != null)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(19),
                border: Border.all(color: _border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.cloud_off_outlined, color: _muted, size: 25),

                  const SizedBox(height: 10),

                  const Text(
                    'Unable to load your financial profile.',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _forest,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    widget.financialProfileError!,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      color: _muted,
                    ),
                  ),

                  const SizedBox(height: 10),

                  TextButton.icon(
                    onPressed: widget.onRetryFinancialProfile,
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Try Again'),
                    style: TextButton.styleFrom(foregroundColor: _forest),
                  ),
                ],
              ),
            )
          // FINANCIAL BEHAVIOR DATA
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _border),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x080B2B16),
                    blurRadius: 15,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _behaviorRow(
                    title: 'Daily Expenses',
                    value: _financialAmountDisplay(
                      widget.financialProfile?['daily_expense'],
                    ),
                    icon: Icons.calendar_today_outlined,
                    tint: _pinkLight,
                    iconColor: const Color(0xFFC65C70),
                  ),

                  const Divider(height: 1, color: _border),

                  _behaviorRow(
                    title: 'Biggest Expense',
                    value:
                        widget.financialProfile?['biggest_expense']
                            ?.toString() ??
                        'Not set',
                    icon: Icons.shopping_bag_outlined,
                    tint: _mint,
                    iconColor: _green,
                  ),

                  const Divider(height: 1, color: _border),

                  _behaviorRow(
                    title: 'Spending Habits',
                    value:
                        (widget.financialProfile?['consumption_habit'] ??
                                'Not set')
                            .toString(),
                    icon: Icons.psychology_outlined,
                    tint: _pinkLight,
                    iconColor: const Color(0xFFC65C70),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 29),

          // INFORMATION
          _sectionHeader(
            'Information',
            subtitle: 'Learn more about Celengance',
          ),

          const SizedBox(height: 13),

          _informationTile(
            icon: Icons.description_outlined,
            title: 'Terms & Conditions',
            subtitle: 'Read the Celengance terms of use',
            onTap: () => showCelenganceTerms(context),
          ),

          const SizedBox(height: 30),

          // FOOTER
          Center(
            child: Column(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: _forest,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.savings_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  'CELENGANCE',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: _forest,
                    letterSpacing: 1.6,
                  ),
                ),

                const SizedBox(height: 4),

                const Text(
                  'Build better financial habits.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 9,
                    color: _muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AiInsightTab extends StatelessWidget {
  final String name;
  final String? summary;
  final String? habitAnalysis;
  final String? goalAnalysis;
  final List<String> recommendations;
  final Map<String, dynamic>? financialHealth;
  final Map<String, dynamic>? personality;
  final List<Map<String, dynamic>> advice;
  final bool isLoading;
  final String? error;
  final VoidCallback onRefresh;

  const _AiInsightTab({
    required this.name,
    required this.summary,
    required this.habitAnalysis,
    required this.goalAnalysis,
    required this.recommendations,
    required this.financialHealth,
    required this.personality,
    required this.advice,
    required this.isLoading,
    required this.error,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    const forest = Color(0xFF0A280F);
    const pink = Color(0xFFF75D80);
    const mint = Color(0xFFE8EFEB);

    return Scaffold(
      backgroundColor: mint,

      appBar: CelenganceHeader(
        name: name,
        backgroundColor: mint,
        action: IconButton(
          tooltip: 'Analisis ulang',
          onPressed: isLoading ? null : onRefresh,
          icon: isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: pink),
                )
              : const Icon(Icons.refresh_rounded, color: forest),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFF1F4), Color(0xFFFFE5EB)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFDE0E7),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      color: pink,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Your AI Financial Assistant',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF6E2638),
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Personalized insights based on your financial activity.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF8C5965),
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FinanceChatScreen()),
                );
              },
              icon: const Icon(Icons.chat_bubble_outline_rounded),
              label: const Text('Ask Finance Assistant'),
            ),

            const SizedBox(height: 14),

            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.insights_rounded, color: forest, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Financial Analysis',
                        style: TextStyle(
                          color: forest,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  if (isLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: CircularProgressIndicator(color: pink),
                      ),
                    )
                  else if (error != null)
                    Text(
                      error!,
                      style: const TextStyle(
                        color: Color(0xFF70434C),
                        fontSize: 13,
                        height: 1.5,
                      ),
                    )
                  else if (summary != null)
                    Text(
                      summary!,
                      style: const TextStyle(
                        color: Color(0xFF354239),
                        fontSize: 13,
                        height: 1.5,
                      ),
                    )
                  else
                    const Text(
                      'Analisis AI belum tersedia.',
                      style: TextStyle(color: Color(0xFF718077), fontSize: 13),
                    ),
                ],
              ),
            ),

            if (goalAnalysis != null && goalAnalysis!.isNotEmpty) ...[
              const SizedBox(height: 12),

              _aiCard(
                icon: Icons.track_changes_rounded,
                title: 'Goal Analysis',
                text: goalAnalysis!,
                color: forest,
              ),
            ],

            if (habitAnalysis != null && habitAnalysis!.isNotEmpty) ...[
              const SizedBox(height: 12),
              _aiCard(
                icon: Icons.auto_awesome_rounded,
                title: 'Analisis Kebiasaan Belanja',
                text: habitAnalysis!,
                color: forest,
              ),
            ],

            if (financialHealth != null) ...[
              const SizedBox(height: 12),

              _aiCard(
                icon: Icons.health_and_safety_outlined,
                title: 'Financial Health',
                text:
                    'Category: ${financialHealth!['category'] ?? '-'}\n'
                    'Score: ${financialHealth!['score'] ?? '-'} / 100',
                color: forest,
              ),
            ],

            if (personality != null) ...[
              const SizedBox(height: 12),

              _aiCard(
                icon: Icons.psychology_alt_outlined,
                title: 'Financial Personality',
                text:
                    '${personality!['personality'] ?? '-'}\n'
                    'Score: ${personality!['score'] ?? '-'}\n\n'
                    '${personality!['insight'] ?? 'Belum ada insight keuangan.'}',
                color: forest,
              ),
            ],

            if (advice.isNotEmpty) ...[
              for (final item in advice) ...[
                const SizedBox(height: 12),

                _aiCard(
                  icon: Icons.tips_and_updates_outlined,
                  title: item['title']?.toString() ?? 'Financial Advice',
                  text: item['message']?.toString() ?? '',
                  color: forest,
                ),
              ],
            ],

            if (recommendations.isNotEmpty) ...[
              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.lightbulb_outline_rounded,
                          color: pink,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Recommendations',
                          style: TextStyle(
                            color: forest,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    ...recommendations
                        .take(5)
                        .map(
                          (recommendation) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.check_circle_outline_rounded,
                                  color: pink,
                                  size: 17,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    recommendation,
                                    style: const TextStyle(
                                      color: Color(0xFF526259),
                                      fontSize: 13,
                                      height: 1.45,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _aiCard({
    required IconData icon,
    required String title,
    required String text,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.10), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D073B20),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 18),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'AI Financial Assistant',
                      style: TextStyle(
                        color: Color(0xFF9AA49D),
                        fontSize: 7,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEEF2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      color: Color(0xFFF75D80),
                      size: 9,
                    ),
                    SizedBox(width: 3),
                    Text(
                      'AI',
                      style: TextStyle(
                        color: Color(0xFFF75D80),
                        fontSize: 7,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 13),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAF9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 2),
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),

                const SizedBox(width: 7),

                Expanded(
                  child: Text(
                    text,
                    style: const TextStyle(
                      color: Color(0xFF526259),
                      fontSize: 10.5,
                      height: 1.5,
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
}
