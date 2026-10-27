import 'dart:convert';

import 'package:intl/intl.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import 'transaction_screen.dart';
import 'goals_screen.dart';
import '../services/api_service.dart';
import '../widgets/celengance_header.dart';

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
  int selectedIndex = 0;
  bool _isAiLoading = false;
  String? _aiSummary;
  String? _aiGoalAnalysis;
  String? _aiError;
  List<String> _aiRecommendations = [];
  Map<String, dynamic>? _aiAllocation;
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
      if (allocation is Map) {
        if (!mounted) return;
        setState(() {
          _aiAllocation = Map<String, dynamic>.from(allocation);
        });
        await ref.read(goalsProvider.notifier).loadFromApi();
      }

      final result = responseData['ai_insights'];
      if (result == null || result.toString().trim().isEmpty) {
        throw Exception(
          responseData['ai_error']?.toString() ??
              'AI analysis is temporarily unavailable',
        );
      }

      dynamic parsedResult = result;
      if (result is String) {
        final jsonText = result
            .trim()
            .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
            .replaceFirst(RegExp(r'\s*```$'), '');
        try {
          parsedResult = jsonDecode(jsonText);
        } on FormatException {
          parsedResult = result;
        }
      }

      if (!mounted) return;
      if (parsedResult is Map) {
        final aiData = Map<String, dynamic>.from(parsedResult);
        final recommendations = aiData['recommendations'];
        setState(() {
          _aiSummary = aiData['summary']?.toString() ?? result.toString();
          _aiGoalAnalysis = aiData['goal_analysis']?.toString();
          _aiRecommendations = recommendations is List
              ? recommendations.whereType<String>().toList()
              : [];
        });
      } else {
        setState(() {
          _aiSummary = result.toString();
          _aiGoalAnalysis = null;
          _aiRecommendations = [];
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _aiError = error.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isAiLoading = false);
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
    const forest = Color(0xFF0A280F);
    const mint = Color(0xFFE8EFEB);
    ref.listen(transactionsProvider, (previous, next) {
      if (previous != next) {
        setState(() => _transactionSummary = null);
        _loadTransactionSummary();
      }
    });
    final authState = ref.watch(authProvider);
    final displayName = authState.name ?? widget.name;
    final transactions = ref.watch(transactionsProvider);
    final goals = ref.watch(goalsProvider);
    final transactionIncome = transactions
        .where((item) => item.type == 'income')
        .fold<int>(0, (sum, item) => sum + item.amount);
    final transactionExpense = transactions
        .where((item) => item.type == 'expense')
        .fold<int>(0, (sum, item) => sum + item.amount);
    final incomeValue = _transactionSummary?['income'] ?? transactionIncome;
    final expense = _transactionSummary?['expense'] ?? transactionExpense;
    final remaining =
        _transactionSummary?['balance'] ?? (incomeValue - expense);

    return Scaffold(
      backgroundColor: mint,
      body: IndexedStack(
        index: selectedIndex,
        children: [
          RefreshIndicator(
            onRefresh: _refreshFinancialData,
            child: CustomScrollView(
              slivers: [
                CelenganceSliverHeader(
                  name: displayName,
                  backgroundColor: mint,
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 90),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      Text(
                        DateFormat(
                          'EEEE, dd MMMM yyyy',
                          'en_US',
                        ).format(DateTime.now()),
                        style: const TextStyle(
                          fontSize: 8,
                          color: Color(0xFF8A958E),
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        'Good morning, $displayName!',
                        style: const TextStyle(
                          fontSize: 22,
                          color: forest,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),

                      const SizedBox(height: 7),

                      Row(
                        children: [
                          _pill('KEEP IT UP', const Color(0xFFD6F0DF), forest),
                          const SizedBox(width: 7),
                          const Text(
                            'Here is your financial overview',
                            style: TextStyle(
                              fontSize: 8,
                              color: Color(0xFF7D897F),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 13),
                      _balanceCard(forest, remaining),
                      const SizedBox(height: 8),
                      _healthCard(forest),
                      const SizedBox(height: 9),
                      _insightCard(),
                      const SizedBox(height: 9),
                      _allocationCard(),
                      const SizedBox(height: 12),
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 1.65,
                        children: [
                          _metric(
                            'Monthly Income',
                            'Rp${formatRupiah(incomeValue.toString())}',
                            Icons.arrow_downward_rounded,
                            const Color(0xFFDAF4E1),
                            forest,
                          ),
                          _metric(
                            'Monthly Expenses',
                            'Rp${formatRupiah(expense.toString())}',
                            Icons.arrow_upward_rounded,
                            const Color(0xFFFFE4EA),
                            const Color(0xFFF75D80),
                          ),
                          _metric(
                            'AI Savings',
                            'Rp${formatRupiah(_allocationAmount('savings').toString())}',
                            Icons.savings_outlined,
                            const Color(0xFFE0F5E6),
                            forest,
                          ),
                          _metric(
                            'AI Invest',
                            'Rp${formatRupiah(_allocationAmount('invest').toString())}',
                            Icons.trending_up_rounded,
                            const Color(0xFFFFE4EA),
                            const Color(0xFFF75D80),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _goalCard(forest, goals, displayName),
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
            goalAnalysis: _aiGoalAnalysis,
            recommendations: _aiRecommendations,
            isLoading: _isAiLoading,
            error: _aiError,
            onRefresh: _loadAiAnalysis,
          ),

          _ProfileScreen(
            name: displayName,
            income: incomeValue,
            expense: expense,
          ),
        ],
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
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          setState(() {
            selectedIndex = index;
          });
        },
        child: SizedBox(
          height: 68,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isSelected ? activeIcon : icon,
                size: 22,
                color: isSelected ? forest : const Color(0xFF8A958E),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 8,
                  color: isSelected ? forest : const Color(0xFF8A958E),
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigation(Color forest) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Container(
          height: 68,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(34),
            boxShadow: const [
              BoxShadow(
                color: Color(0x18063B20),
                blurRadius: 24,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              _bottomNavigationItem(
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
                label: 'Home',
                index: 0,
                forest: forest,
              ),

              _bottomNavigationItem(
                icon: Icons.track_changes_outlined,
                activeIcon: Icons.track_changes_rounded,
                label: 'Goals',
                index: 2,
                forest: forest,
              ),

              // AI BUTTON
              Expanded(
                child: Center(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        selectedIndex = 3;
                      });
                    },
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDE8ED),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFF75D80),
                          width: 1.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x25F75D80),
                            blurRadius: 12,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: Color(0xFFF75D80),
                        size: 25,
                      ),
                    ),
                  ),
                ),
              ),

              _bottomNavigationItem(
                icon: Icons.receipt_long_outlined,
                activeIcon: Icons.receipt_long_rounded,
                label: 'Transactions',
                index: 1,
                forest: forest,
              ),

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
    );
  }

  Widget _pill(String text, Color background, Color foreground) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: foreground.withValues(alpha: 0.08), width: 0.8),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 6.5,
        color: foreground,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.15,
      ),
    ),
  );

  Widget _balanceCard(Color forest, int remaining) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [
        BoxShadow(
          color: Color(0x10073B20),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: const Color(0xFFE8F2EC),
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Icon(
            Icons.account_balance_wallet_rounded,
            color: Color(0xFF3D6B50),
            size: 17,
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Current Balance',
                style: TextStyle(
                  color: Color(0xFF7A8880),
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Rp ${formatRupiah(remaining.toString())}',
                style: TextStyle(
                  color: forest,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),

        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: const Color(0xFFF7F9F8),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.visibility_outlined,
            size: 16,
            color: Color(0xFF809087),
          ),
        ),
      ],
    ),
  );

  Widget _healthCard(Color forest) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D073B20),
          blurRadius: 16,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: const Color(0xFFFFEEF2),
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Icon(
            Icons.favorite_rounded,
            color: Color(0xFFF75D80),
            size: 17,
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Financial Health Score',
                style: TextStyle(
                  fontSize: 10,
                  color: Color(0xFF718078),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  Text(
                    '82',
                    style: TextStyle(
                      color: forest,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      height: 1,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    '/ 100',
                    style: TextStyle(
                      color: Color(0xFF9AA59F),
                      fontSize: 9,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        _pill('Excellent', const Color(0xFFD9F3DF), const Color(0xFF4B9A60)),
      ],
    ),
  );

  Widget _insightCard() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF2F5),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.auto_awesome, color: Color(0xFFF75D80), size: 17),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'AI Financial Insight',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF914050),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Analisis ulang',
              onPressed: _isAiLoading ? null : _loadAiAnalysis,
              visualDensity: VisualDensity.compact,
              icon: _isAiLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(
                      Icons.refresh_rounded,
                      color: Color(0xFF914050),
                      size: 19,
                    ),
            ),
          ],
        ),
        if (_isAiLoading && _aiSummary == null) ...[
          const LinearProgressIndicator(
            minHeight: 3,
            color: Color(0xFFF08AA0),
            backgroundColor: Color(0xFFF9DCE3),
          ),
          const SizedBox(height: 9),
          const Text(
            'AI sedang menganalisis data keuanganmu...',
            style: TextStyle(fontSize: 11, color: Color(0xFF914050)),
          ),
        ] else if (_aiError != null) ...[
          Text(
            'Analisis belum tersedia: $_aiError',
            style: const TextStyle(fontSize: 11, color: Color(0xFF914050)),
          ),
          const SizedBox(height: 5),
          const Text(
            'Periksa koneksi backend dan konfigurasi AI_API_KEY, lalu coba lagi.',
            style: TextStyle(fontSize: 10, color: Color(0xFF914050)),
          ),
        ] else if (_aiSummary != null) ...[
          Text(
            _aiSummary!,
            style: const TextStyle(
              fontSize: 12,
              height: 1.45,
              color: Color(0xFF3A3538),
              fontWeight: FontWeight.w600,
            ),
          ),
          if (_aiGoalAnalysis != null && _aiGoalAnalysis!.isNotEmpty) ...[
            const SizedBox(height: 7),
            Text(
              _aiGoalAnalysis!,
              style: const TextStyle(
                fontSize: 11,
                height: 1.4,
                color: Color(0xFF70434C),
              ),
            ),
          ],
          if (_aiRecommendations.isNotEmpty) ...[
            const SizedBox(height: 7),
            ..._aiRecommendations
                .take(3)
                .map(
                  (recommendation) => Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 14,
                          color: Color(0xFFB65D71),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            recommendation,
                            style: const TextStyle(
                              fontSize: 11,
                              height: 1.35,
                              color: Color(0xFF70434C),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ] else ...[
          const Text(
            'Analisis AI akan dimuat saat dashboard dibuka.',
            style: TextStyle(fontSize: 11, color: Color(0xFF914050)),
          ),
        ],
      ],
    ),
  );

  Widget _metric(
    String label,
    String value,
    IconData icon,
    Color tint,
    Color color,
  ) => Container(
    padding: const EdgeInsets.fromLTRB(12, 11, 12, 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A073B20),
          blurRadius: 14,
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
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, color: color, size: 14),
            ),

            const SizedBox(width: 8),

            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 9,
                  color: Color(0xFF718077),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),

        const Spacer(),

        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            color: color == const Color(0xFFF75D80)
                ? const Color(0xFFB55568)
                : const Color(0xFF173B27),
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
        ),

        const SizedBox(height: 3),

        Row(
          children: [
            Icon(
              Icons.trending_up_rounded,
              size: 9,
              color: const Color(0xFF77A582),
            ),
            const SizedBox(width: 3),
            const Text(
              '+ 12% from last month',
              style: TextStyle(
                fontSize: 6.5,
                color: Color(0xFF77A582),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    ),
  );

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

  Widget _goalCard(Color forest, List<GoalItem> goals, String userName) {
    final saved = goals.fold<int>(
      0,
      (total, goal) => total + goal.currentAmount,
    );
    final target = goals.fold<int>(
      0,
      (total, goal) => total + goal.targetAmount,
    );
    final progress = target == 0 ? 0.0 : (saved / target).clamp(0.0, 1.0);
    final completedGoals = goals
        .where(
          (goal) =>
              goal.targetAmount > 0 && goal.currentAmount >= goal.targetAmount,
        )
        .length;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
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
                    duration: 1,
                  ),
                ),
              ),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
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
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F2EC),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.track_changes_rounded,
                      color: forest,
                      size: 17,
                    ),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total Goals Progress',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF435249),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          goals.isEmpty
                              ? 'Belum ada tujuan tersimpan'
                              : '${goals.length} tujuan keuangan',
                          style: const TextStyle(
                            fontSize: 7.5,
                            color: Color(0xFF9AA49D),
                          ),
                        ),
                      ],
                    ),
                  ),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F2EC),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${(progress * 100).toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 10,
                            color: forest,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (goals.isNotEmpty) ...[
                          const SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 12,
                            color: forest,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Rp ${formatRupiah(saved.toString())}',
                    style: TextStyle(
                      fontSize: 18,
                      color: forest,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 2),
                    child: Text(
                      'terkumpul',
                      style: TextStyle(
                        fontSize: 8,
                        color: Color(0xFF8D9992),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 2),

              Text(
                'dari target Rp ${formatRupiah(target.toString())}',
                style: const TextStyle(fontSize: 8, color: Color(0xFF9AA49D)),
              ),

              const SizedBox(height: 11),

              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Stack(
                  children: [
                    Container(
                      height: 8,
                      width: double.infinity,
                      color: const Color(0xFFFFE8ED),
                    ),
                    FractionallySizedBox(
                      widthFactor: progress,
                      child: Container(
                        height: 8,
                        decoration: BoxDecoration(
                          color: const Color(0xFF5C9674),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.flag_outlined,
                        size: 11,
                        color: Color(0xFF8D9992),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${goals.length} tujuan aktif',
                        style: const TextStyle(
                          fontSize: 7.5,
                          color: Color(0xFF8D9992),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 11,
                        color: Color(0xFF8D9992),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$completedGoals tercapai',
                        style: const TextStyle(
                          fontSize: 7.5,
                          color: Color(0xFF8D9992),
                        ),
                      ),
                    ],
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

class _ProfileScreen extends StatelessWidget {
  final String name;
  final int income;
  final int expense;
  const _ProfileScreen({
    required this.name,
    required this.income,
    required this.expense,
  });

  @override
  Widget build(BuildContext context) {
    final accountName = name.trim();
    final displayName = accountName.isEmpty
        ? 'Pengguna Celengance'
        : accountName;
    final initial = accountName.isEmpty
        ? 'C'
        : accountName.substring(0, 1).toUpperCase();

    return Scaffold(
      backgroundColor: const Color(0xFFE8EFEB),

      appBar: CelenganceHeader(
        name: name,
        backgroundColor: const Color(0xFFE8EFEB),
      ),

      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          const Text(
            'Profil keuangan',
            style: TextStyle(
              color: Color(0xFF435249),
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0D073B20),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDE8ED),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFF75D80),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      initial,
                      style: const TextStyle(
                        color: Color(0xFFF75D80),
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  displayName,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF0A280F),
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),

                const SizedBox(height: 5),

                const Text(
                  'Celengance User',
                  style: TextStyle(
                    color: Color(0xFF8A958E),
                    fontSize: 8,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const SizedBox(height: 14),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD9F3DF),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Text(
                    'FINANCIAL PROFILE',
                    style: TextStyle(
                      color: Color(0xFF4B9A60),
                      fontSize: 6.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          const Text(
            'Financial Overview',
            style: TextStyle(
              color: Color(0xFF435249),
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 8),

          _profileValue(
            'Pendapatan bulan ini',
            'Rp${formatRupiah(income.toString())}',
            Icons.account_balance_wallet_outlined,
            const Color(0xFFE8F2EC),
            const Color(0xFF3D6B50),
          ),

          const SizedBox(height: 9),

          _profileValue(
            'Pengeluaran bulan ini',
            'Rp${formatRupiah(expense.toString())}',
            Icons.receipt_long_outlined,
            const Color(0xFFFFEEF2),
            const Color(0xFFF75D80),
          ),
        ],
      ),
    );
  }

  Widget _profileValue(
    String label,
    String value,
    IconData icon,
    Color tint,
    Color iconColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A073B20),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: iconColor, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF718077),
                fontSize: 9,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF0A280F),
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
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
  final String? goalAnalysis;
  final List<String> recommendations;
  final bool isLoading;
  final String? error;
  final VoidCallback onRefresh;
  const _AiInsightTab({
    required this.name,
    required this.summary,
    required this.goalAnalysis,
    required this.recommendations,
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
        border: Border.all(color: color.withOpacity(0.10), width: 1),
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
                  color: color.withOpacity(0.10),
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
