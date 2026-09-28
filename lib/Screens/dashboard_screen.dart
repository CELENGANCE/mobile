import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import 'transaction_screen.dart';
import 'goals_screen.dart';
import '../services/api_service.dart';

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
  bool _isAiLoading = false;
  String? _aiSummary;
  String? _aiGoalAnalysis;
  String? _aiError;
  List<String> _aiRecommendations = [];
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

  double calculateProgress() {
    final target = int.tryParse(price) ?? 0;
    final saved = ref.read(transactionsProvider.notifier).getNetBalance();
    if (target == 0) return 0;
    return (saved / target).clamp(0, 1).toDouble();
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
    final transactionIncome = transactions
        .where((item) => item.type == 'income')
        .fold<int>(0, (sum, item) => sum + item.amount);
    final transactionExpense = transactions
        .where((item) => item.type == 'expense')
        .fold<int>(0, (sum, item) => sum + item.amount);
    final incomeValue = _transactionSummary?['income'] ?? transactionIncome;
    final expense = _transactionSummary?['expense'] ?? transactionExpense;
    final remaining = _transactionSummary?['balance'] ?? (incomeValue - expense);

    return Scaffold(
      key: _scaffoldKey,
      drawer: _navigationDrawer(forest),
      backgroundColor: mint,
      body: IndexedStack(
        index: selectedIndex,
        children: [
          CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                toolbarHeight: 65,
                backgroundColor: mint,
                surfaceTintColor: mint,
                elevation: 0,
                leading: IconButton(
                  tooltip: 'Buka menu',
                  onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  icon: const Icon(Icons.menu_rounded, color: forest),
                ),
                title: const Text(
                  'Celengance',
                  style: TextStyle(
                    color: forest,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                centerTitle: true,
                actions: [
                  const Icon(
                    Icons.notifications_none_rounded,
                    color: Color(0xFF738078),
                    size: 20,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 10, right: 14),
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: const Color(0xFFE4D7D1),
                      child: Text(
                        displayName.isEmpty
                            ? 'JD'
                            : displayName.substring(0, 1).toUpperCase(),
                        style: const TextStyle(
                          fontSize: 9,
                          color: forest,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 90),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    const Text(
                      'Sunday, 20 September 2025',
                      style: TextStyle(fontSize: 7, color: Color(0xFF9AA49D)),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Good morning, $displayName!',
                      style: const TextStyle(
                        fontSize: 20,
                        color: forest,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    _pill('KEEP IT UP!', const Color(0xFFD6F0DF), forest),
                    const SizedBox(height: 5),
                    const Text(
                      "Here's your financial overview today",
                      style: TextStyle(fontSize: 8, color: Color(0xFF7D897F)),
                    ),
                    const SizedBox(height: 13),
                    _balanceCard(forest, remaining),
                    const SizedBox(height: 8),
                    _healthCard(forest),
                    const SizedBox(height: 9),
                    _insightCard(),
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
                          'Monthly Savings',
                          'Rp${formatRupiah(remaining.toString())}',
                          Icons.savings_outlined,
                          const Color(0xFFE0F5E6),
                          forest,
                        ),
                        _metric(
                          'Investments',
                          'Rp 6.100.000',
                          Icons.trending_up_rounded,
                          const Color(0xFFFFE4EA),
                          const Color(0xFFF75D80),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _goalCard(forest),
                  ]),
                ),
              ),
            ],
          ),
          TransactionScreen(onOpenMenu: _openMenu),
          GoalsScreen(
            name: name,
            goal: goal,
            price: price,
            duration: duration,
            income: income,
            onOpenMenu: _openMenu,
          ),
          _ProfileScreen(
            name: name,
            income: income,
            daily: daily,
            onOpenMenu: _openMenu,
          ),
        ],
      ),
    );
  }

  void _openMenu() => _scaffoldKey.currentState?.openDrawer();

  Widget _navigationDrawer(Color forest) => Drawer(
    width: 300,
    backgroundColor: Colors.white,
    child: SafeArea(
      child: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 18, 20),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: Color(0xFF0A280F),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'Celengance',
                  style: TextStyle(
                    color: Color(0xFF0A280F),
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Tutup menu',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE6EBE7)),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 21,
                  backgroundColor: const Color(0xFFE4EEE6),
                  child: Text(
                    name.isEmpty ? 'JD' : name[0].toUpperCase(),
                    style: TextStyle(
                      color: forest,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name.isEmpty ? 'Pengguna Celengance' : name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF26372D),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Akun pribadi',
                        style: TextStyle(
                          color: Color(0xFF87928A),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(22, 8, 16, 8),
            child: Text(
              'MENU UTAMA',
              style: TextStyle(
                color: Color(0xFF9AA49D),
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
          ),
          _drawerItem('Dashboard', Icons.dashboard_outlined, 0, forest),
          _drawerItem(
            'Financial Goals',
            Icons.track_changes_rounded,
            2,
            forest,
          ),
          _drawerItem('Transactions', Icons.receipt_long_outlined, 1, forest),
          _drawerItem('Analytics', Icons.donut_large_rounded, 0, forest),
          _drawerItem('AI Insight', Icons.auto_awesome_outlined, 0, forest),
          _drawerItem('Reports', Icons.assessment_outlined, 0, forest),
          _drawerItem('Settings', Icons.settings_outlined, 3, forest),
          const Divider(height: 1, color: Color(0xFFE6EBE7)),
          const Padding(
            padding: EdgeInsets.fromLTRB(22, 16, 22, 20),
            child: Row(
              children: [
                Icon(Icons.circle, size: 9, color: Color(0xFF5C9674)),
                SizedBox(width: 9),
                Text(
                  'Backend terhubung',
                  style: TextStyle(color: Color(0xFF607067), fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _drawerItem(String label, IconData icon, int index, Color forest) {
    final selected = selectedIndex == index;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: ListTile(
        selected: selected,
        selectedColor: forest,
        selectedTileColor: const Color(0xFFEAF2EC),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        leading: Icon(icon, size: 20),
        title: Text(label, style: const TextStyle(fontSize: 13)),
        onTap: () {
          setState(() => selectedIndex = index);
          Navigator.pop(context);
        },
      ),
    );
  }

  Widget _pill(String text, Color background, Color foreground) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 6,
        color: foreground,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  Widget _balanceCard(Color forest, int remaining) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D073B20),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      children: [
        const Icon(
          Icons.account_balance_wallet_outlined,
          color: Color(0xFF6E8274),
          size: 14,
        ),
        const SizedBox(width: 6),
        Text(
          'Rp ${formatRupiah(remaining.toString())}',
          style: TextStyle(
            color: forest,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        const Spacer(),
        const Icon(
          Icons.visibility_outlined,
          size: 15,
          color: Color(0xFF809087),
        ),
      ],
    ),
  );

  Widget _healthCard(Color forest) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Icon(Icons.favorite_border_rounded, color: forest, size: 13),
        const SizedBox(width: 5),
        const Text(
          'Financial Health Score',
          style: TextStyle(fontSize: 8, color: Color(0xFF526259)),
        ),
        const Spacer(),
        _pill('Excellent', const Color(0xFFD9F3DF), const Color(0xFF4B9A60)),
        const SizedBox(width: 7),
        Text(
          '82',
          style: TextStyle(
            color: forest,
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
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
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 11),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 7, color: Color(0xFF718077)),
              ),
            ),
          ],
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontSize: 10,
            color: color == const Color(0xFFF75D80)
                ? const Color(0xFFB55568)
                : const Color(0xFF173B27),
            fontWeight: FontWeight.w800,
          ),
        ),
        const Text(
          '+ 12% from last month',
          style: TextStyle(fontSize: 5.5, color: Color(0xFF77A582)),
        ),
      ],
    ),
  );

  Widget _goalCard(Color forest) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.track_changes_rounded, color: forest, size: 14),
            const SizedBox(width: 6),
            const Text(
              'Total Goals Progress',
              style: TextStyle(
                fontSize: 9,
                color: Color(0xFF435249),
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            Text(
              '${(calculateProgress() * 100).toStringAsFixed(0)}%',
              style: TextStyle(
                fontSize: 8,
                color: forest,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Rp ${formatRupiah(price)}',
          style: TextStyle(
            fontSize: 13,
            color: forest,
            fontWeight: FontWeight.w800,
          ),
        ),
        const Text(
          'of Rp 200.000.000',
          style: TextStyle(fontSize: 7, color: Color(0xFF9AA49D)),
        ),
        const SizedBox(height: 9),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: calculateProgress(),
            minHeight: 5,
            backgroundColor: const Color(0xFFFFE4EA),
            color: const Color(0xFF5C9674),
          ),
        ),
        const SizedBox(height: 6),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Target: Dec 2028',
              style: TextStyle(fontSize: 6.5, color: Color(0xFF9AA49D)),
            ),
            Text(
              'Try 3m left',
              style: TextStyle(fontSize: 6.5, color: Color(0xFF9AA49D)),
            ),
          ],
        ),
      ],
    ),
  );
}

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
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFE8EFEB),
    appBar: AppBar(
      leading: IconButton(
        tooltip: 'Buka menu',
        onPressed: onOpenMenu,
        icon: const Icon(Icons.menu_rounded, color: Color(0xFF0A280F)),
      ),
      title: const Text('Profil'),
      backgroundColor: const Color(0xFFE8EFEB),
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        CircleAvatar(
          radius: 34,
          backgroundColor: Colors.white,
          child: Text(
            name.isEmpty ? 'A' : name[0].toUpperCase(),
            style: const TextStyle(
              color: Color(0xFF0A280F),
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          name.isEmpty ? 'Pengguna Celengance' : name,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFF0A280F),
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 24),
        _profileValue('Pendapatan bulanan', 'Rp${formatRupiah(income)}'),
        const SizedBox(height: 10),
        _profileValue('Pengeluaran harian', 'Rp${formatRupiah(daily)}'),
      ],
    ),
  );

  Widget _profileValue(String label, String value) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Color(0xFF718077), fontSize: 12),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFF0A280F),
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}
