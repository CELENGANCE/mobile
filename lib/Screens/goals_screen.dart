import 'dart:ui';

import '../theme/app_background.dart';
import '../theme/app_colors.dart';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../services/api_service.dart';
import '../widgets/celengance_header.dart';
import 'goal_input_screen.dart';

const _forest = AppColors.primary;
const _ink = AppColors.textPrimary;
const _muted = Color(0xFF68756D);
const _line = AppColors.border;

String _rupiah(int amount) {
  final isNegative = amount < 0;
  final formatted = amount.abs().toString().replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (match) => '${match[1]}.',
  );
  return isNegative ? '-$formatted' : formatted;
}

IconData _goalIcon(String title) {
  final value = title.toLowerCase();

  if (value.contains('vehicle') ||
      value.contains('car') ||
      value.contains('motor')) {
    return Icons.directions_car_rounded;
  }

  if (value.contains('jersey') ||
      value.contains('shirt') ||
      value.contains('clothing')) {
    return Icons.checkroom_rounded;
  }

  if (value.contains('book')) {
    return Icons.menu_book_rounded;
  }

  if (value.contains('home') || value.contains('house')) {
    return Icons.home_rounded;
  }

  if (value.contains('travel') ||
      value.contains('holiday') ||
      value.contains('vacation')) {
    return Icons.flight_takeoff_rounded;
  }

  if (value.contains('emergency')) {
    return Icons.health_and_safety_rounded;
  }

  return Icons.flag_rounded;
}

class GoalsScreen extends ConsumerStatefulWidget {
  final String name;
  final String goal;
  final String price;
  final String duration;
  final String income;

  const GoalsScreen({
    super.key,
    required this.name,
    required this.goal,
    required this.price,
    required this.duration,
    required this.income,
  });

  @override
  ConsumerState<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends ConsumerState<GoalsScreen> {
  int? _monthlySavingsAllocation;
  double? _savingsPercentage;
  String? _allocationError;
  final Map<int, int> _goalAllocationAmounts = {};
  final Map<int, int> _savedGoalAllocationAmounts = {};
  bool _isSavingAllocation = false;

  @override
  void initState() {
    super.initState();
    _loadSavingsAllocation();
  }

  Future<void> _loadSavingsAllocation() async {
    try {
      final response = await ApiService.getFinancialAdvice();
      final data = response['data'];
      final allocation = data is Map ? data['ai_allocation'] : null;
      final savings = allocation is Map ? allocation['savings'] : null;
      if (savings is! Map || savings['amount'] is! num) {
        throw Exception('Alokasi savings AI belum tersedia.');
      }

      final contributions = allocation['goal_contributions'];
      final initialAllocations = <int, int>{};
      if (contributions is List) {
        for (final contribution in contributions) {
          if (contribution is! Map ||
              contribution['goal_id'] is! num ||
              contribution['amount'] is! num) {
            continue;
          }
          initialAllocations[(contribution['goal_id'] as num).toInt()] =
              (contribution['amount'] as num).round();
        }
      }

      final allocatedAmount = (savings['amount'] as num).round();
      final rawPercentage = savings['percentage'];

      if (!mounted) return;
      setState(() {
        _monthlySavingsAllocation = allocatedAmount;
        _savingsPercentage = rawPercentage is num
            ? rawPercentage.toDouble()
            : null;
        _goalAllocationAmounts
          ..clear()
          ..addAll(initialAllocations);
        _savedGoalAllocationAmounts
          ..clear()
          ..addAll(initialAllocations);
        _allocationError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _allocationError = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  int get _totalGoalAllocation => _goalAllocationAmounts.values.fold<int>(
    0,
    (total, amount) => total + amount,
  );

  /// Menghitung kapasitas maksimal pool savings yang tersedia untuk user.
  /// Jika AI memberikan persentase dan netCashflow > 0, gunakan proporsi saldo;
  /// jika tidak, gunakan nominal alokasi bulanan dari AI.
  int _effectiveSavingsPool(int netCashflow) {
    final aiAmount = _monthlySavingsAllocation ?? 0;
    if (_savingsPercentage != null &&
        _savingsPercentage! > 0 &&
        netCashflow > 0) {
      final fromBalance = (netCashflow * (_savingsPercentage! / 100)).round();
      return fromBalance > 0 ? fromBalance : aiAmount;
    }
    return aiAmount;
  }

  void _updateGoalAllocation(int goalId, int amount, int savingsPool) {
    final goal = ref
        .read(goalsProvider)
        .firstWhere((item) => item.id == goalId);
    final currentAllocation = _goalAllocationAmounts[goalId] ?? 0;
    final savedAllocation = _savedGoalAllocationAmounts[goalId] ?? 0;
    final otherAllocations = _totalGoalAllocation - currentAllocation;
    final maxAmount = [
      (goal.targetAmount - goal.currentAmount + savedAllocation)
          .clamp(0, 0x7fffffff)
          .toInt(),
      (savingsPool - otherAllocations).clamp(0, 0x7fffffff).toInt(),
    ].reduce((left, right) => left < right ? left : right);

    setState(() {
      _goalAllocationAmounts[goalId] = amount.clamp(0, maxAmount).toInt();
    });
  }

  Future<void> _showGoalAllocationDialog({
    required int goalId,
    required String goalName,
    required int currentAmount,
    required int maxSavingsAllocation,
    required int maxGoalAmount,
    required int savingsPool,
  }) async {
    final controller = TextEditingController(text: currentAmount.toString());
    String? inputError;
    final maxAllowed = maxSavingsAllocation < maxGoalAmount
        ? maxSavingsAllocation
        : maxGoalAmount;

    final amount = await showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFFF8FAF8),
          surfaceTintColor: Colors.transparent,
          elevation: 8,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          titlePadding: const EdgeInsets.fromLTRB(22, 24, 22, 6),
          contentPadding: const EdgeInsets.fromLTRB(22, 8, 22, 12),
          actionsPadding: const EdgeInsets.fromLTRB(22, 4, 22, 20),

          title: const Text(
            'Set Allocation',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0B2B16),
              letterSpacing: -0.3,
            ),
          ),

          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                goalName,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF68756D),
                ),
              ),

              const SizedBox(height: 16),

              // ALLOCATION INFORMATION
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3EC),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Remaining Savings Pool',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              color: Color(0xFF68756D),
                            ),
                          ),
                        ),
                        Text(
                          'Rp${_rupiah(maxSavingsAllocation)}',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0B2B16),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Remaining Goal Target',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              color: Color(0xFF68756D),
                            ),
                          ),
                        ),
                        Text(
                          'Rp${_rupiah(maxGoalAmount)}',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0B2B16),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // ALLOCATION INPUT
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF1A241D),
                ),
                decoration: InputDecoration(
                  labelText: 'Allocation Amount',
                  labelStyle: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: Color(0xFF68756D),
                  ),
                  prefixText: 'Rp ',
                  prefixStyle: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0B2B16),
                  ),
                  helperText: 'Maximum available: Rp${_rupiah(maxAllowed)}',
                  helperStyle: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    color: Color(0xFF68756D),
                  ),
                  errorText: inputError,
                  errorStyle: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 16,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFDCE4DE)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: Color(0xFF0B2B16),
                      width: 1.3,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Colors.redAccent),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: Colors.redAccent,
                      width: 1.3,
                    ),
                  ),
                ),
                onChanged: (value) {
                  final parsed = int.tryParse(value);
                  setDialogState(() {
                    if (parsed != null && parsed > maxSavingsAllocation) {
                      inputError = 'Amount exceeds the remaining savings pool.';
                    } else if (parsed != null && parsed > maxGoalAmount) {
                      inputError = 'Amount exceeds the remaining goal target.';
                    } else {
                      inputError = null;
                    }
                  });
                },
              ),
            ],
          ),

          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF0B2B16),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

            FilledButton(
              onPressed: () {
                final parsed = int.tryParse(controller.text.trim());

                if (parsed == null) {
                  setDialogState(
                    () => inputError = 'Please enter an amount. Use 0 to remove the allocation.',
                  );
                  return;
                }

                if (parsed > maxSavingsAllocation) {
                  setDialogState(
                    () => inputError =
                        'Amount exceeds the remaining savings pool.',
                  );
                  return;
                }

                if (parsed > maxGoalAmount) {
                  setDialogState(
                    () => inputError =
                        'Amount exceeds the remaining goal target.',
                  );
                  return;
                }

                Navigator.pop(dialogContext, parsed);
              },
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF0B2B16),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Apply',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    controller.dispose();

    if (amount != null && mounted) {
      _updateGoalAllocation(goalId, amount, savingsPool);
    }
  }

  Future<void> _saveGoalAllocations(int savingsPool) async {
    final goals = ref.read(goalsProvider);
    final allocations = goals
        .map(
          (goal) => {
            'goal_id': goal.id,
            'amount': _goalAllocationAmounts[goal.id] ?? 0,
          },
        )
        .toList();
    final hasChanges = goals.any(
      (goal) =>
          (_goalAllocationAmounts[goal.id] ?? 0) !=
          (_savedGoalAllocationAmounts[goal.id] ?? 0),
    );
    if (!hasChanges || allocations.isEmpty || _isSavingAllocation) return;

    final totalAmount = allocations.fold<int>(
      0,
      (total, item) => total + item['amount']!,
    );
    if (savingsPool <= 0 || totalAmount > savingsPool) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nominal melebihi pool savings')),
      );
      return;
    }

    setState(() => _isSavingAllocation = true);
    try {
      final response = await ApiService.allocateSavingsToGoals(
        allocations: allocations,
      );
      await ref.read(goalsProvider.notifier).loadFromApi();
      if (!mounted) return;
      final updatedGoals = (response['goals'] as List)
          .map((goal) => Map<String, dynamic>.from(goal as Map))
          .toList();
      setState(() {
        _goalAllocationAmounts.clear();
        _savedGoalAllocationAmounts.clear();
        for (final goal in updatedGoals) {
          final goalId = int.parse(goal['id'].toString());
          final amount = int.parse(goal['goal_contribution_amount'].toString());
          _goalAllocationAmounts[goalId] = amount;
          _savedGoalAllocationAmounts[goalId] = amount;
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alokasi savings berhasil disimpan.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSavingAllocation = false);
    }
  }

  Future<void> transferGoalSavings({
    required int sourceGoalId,
    required String sourceGoalName,
    required int sourceBalance,
  }) async {
    final availableGoals = ref
        .read(goalsProvider)
        .where(
          (goal) =>
              goal.id != sourceGoalId && goal.currentAmount < goal.targetAmount,
        )
        .toList();
    if (availableGoals.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Buat goal lain untuk tujuan transfer.')),
      );
      return;
    }
    if (sourceBalance <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Goal ini belum memiliki saldo.')),
      );
      return;
    }

    final controller = TextEditingController();
    var targetGoalId = availableGoals.first.id;
    final transfer = await showDialog<Map<String, int>>(
      context: context,

      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFFF8FBF8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'Transfer Between Goals',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'From $sourceGoalName · Available balance: Rp${_rupiah(sourceBalance)}',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: _muted,
                  ),
                ),

                const SizedBox(height: 16),

                DropdownButtonFormField<int>(
                  initialValue: targetGoalId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Destination Goal',
                  ),
                  items: availableGoals.map((goal) {
                    final remaining = goal.targetAmount - goal.currentAmount;

                    return DropdownMenuItem(
                      value: goal.id,
                      child: Text(
                        '${goal.name} · Remaining Rp${_rupiah(remaining)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => targetGoalId = value);
                    }
                  },
                ),

                const SizedBox(height: 14),

                TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Transfer Amount',
                    prefixText: 'Rp ',
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  'Your total savings and AI allocation will remain unchanged.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    color: _muted,
                  ),
                ),
              ],
            ),
          ),

          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),

            FilledButton(
              onPressed: () {
                final amount = int.tryParse(controller.text.trim());

                if (amount == null || amount <= 0) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter an amount greater than Rp0.'),
                    ),
                  );
                  return;
                }

                Navigator.pop(dialogContext, {
                  'goal_id': targetGoalId,
                  'amount': amount,
                });
              },
              child: const Text('Transfer'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();

    if (transfer == null || !mounted) return;

    final target = availableGoals.firstWhere(
      (goal) => goal.id == transfer['goal_id'],
    );

    final amount = transfer['amount']!;

    if (amount > sourceBalance) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transfer amount exceeds the available balance.'),
        ),
      );
      return;
    }

    if (amount > target.targetAmount - target.currentAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Transfer amount exceeds the destination goal\'s remaining target.',
          ),
        ),
      );
      return;
    }

    try {
      await ApiService.transferGoalAmount(
        sourceGoalId: sourceGoalId,
        targetGoalId: target.id,
        amount: amount,
      );

      await ref.read(goalsProvider.notifier).loadFromApi();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Rp${_rupiah(amount)} transferred to ${target.name}.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.name;
    final goals = ref.watch(goalsProvider);
    final transactions = ref.watch(transactionsProvider);

    final totalIncome = transactions
        .where((item) => item.type == 'income')
        .fold<int>(0, (sum, item) => sum + item.amount);
    final totalExpense = transactions
        .where((item) => item.type == 'expense')
        .fold<int>(0, (sum, item) => sum + item.amount);

    final netCashflow = (totalIncome - totalExpense).clamp(0, 1000000000);
    final totalLockedInGoals = goals.fold<int>(
      0,
      (sum, goal) => sum + goal.currentAmount,
    );
    // Current Balance adalah saldo bebas setelah dikurangi dana yang sudah masuk ke goals
    final availableBalance = (netCashflow - totalLockedInGoals).clamp(
      0,
      1000000000,
    );

    final savingsPool = _effectiveSavingsPool(netCashflow);
    final effectivePercentage =
        _savingsPercentage ??
        (netCashflow > 0 && savingsPool > 0
            ? (savingsPool / netCashflow) * 100
            : null);

    final displayName = name.trim().isEmpty ? 'Celengance User' : name.trim();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AppBackground(
        child: RefreshIndicator(
          onRefresh: () async {
            await ref.read(goalsProvider.notifier).loadFromApi();
            await ref.read(transactionsProvider.notifier).loadFromApi();
            await _loadSavingsAllocation();
          },
          child: CustomScrollView(
            slivers: [
              CelenganceSliverHeader(
                name: displayName,
                backgroundColor: Colors.transparent,
              ),

              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
                sliver: SliverList.list(
                  children: [
                    const Text(
                      'Goals',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        letterSpacing: -0.6,
                      ),
                    ),

                    const SizedBox(height: 6),

                    const Text(
                      'Track your savings and stay on target.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                    ),

                    const SizedBox(height: 16),

                    _BalancePanel(
                      availableBalance: availableBalance,
                      netCashflow: netCashflow,
                      lockedInGoals: totalLockedInGoals,
                    ),

                    const SizedBox(height: 20),
                    _SavingsAllocationPanel(
                      netCashflow: netCashflow,
                      savingsPercentage: effectivePercentage,
                      allocation: _monthlySavingsAllocation != null
                          ? savingsPool
                          : null,
                      remaining: (savingsPool - _totalGoalAllocation)
                          .clamp(0, 0x7fffffff)
                          .toInt(),
                      assigned: _totalGoalAllocation,
                      error: _allocationError,
                    ),
                    const SizedBox(height: 22),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,

                      children: [
                        const Expanded(
                          child: Text(
                            'My Goals',

                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                              letterSpacing: -0.6,
                            ),
                          ),
                        ),

                        FilledButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  const GoalInputScreen(returnToGoals: true),
                            ),
                          ),

                          icon: const Icon(Icons.add_rounded, size: 18),

                          label: const Text(
                            'New Goal',

                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),

                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.softPink,
                            foregroundColor: AppColors.primary,
                            elevation: 0,

                            padding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 12,
                            ),

                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),
                    if (goals.isEmpty)
                      Container(
                        width: double.infinity,

                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 28,
                        ),

                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),

                          border: Border.all(
                            color: AppColors.border.withValues(alpha: 0.5),
                          ),
                        ),

                        child: Column(
                          children: [
                            Container(
                              width: 58,
                              height: 58,

                              decoration: const BoxDecoration(
                                color: AppColors.mint,
                                shape: BoxShape.circle,
                              ),

                              child: const Icon(
                                Icons.flag_outlined,
                                color: AppColors.primary,
                                size: 28,
                              ),
                            ),

                            const SizedBox(height: 14),

                            const Text(
                              'No Goals Yet',

                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),

                            const SizedBox(height: 6),

                            const Text(
                              'Create your first goal and start saving '
                              'for something meaningful.',

                              textAlign: TextAlign.center,

                              style: TextStyle(
                                fontSize: 12,
                                color: _muted,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...goals.map((goal) {
                        final progress = goal.targetAmount == 0
                            ? 0.0
                            : (goal.currentAmount / goal.targetAmount).clamp(
                                0.0,
                                1.0,
                              );
                        final target = goal.targetAmount;
                        final amount = goal.currentAmount;
                        final otherAllocations =
                            _totalGoalAllocation -
                            (_goalAllocationAmounts[goal.id] ?? 0);
                        final maxSavingsForThisGoal =
                            (savingsPool - otherAllocations)
                                .clamp(0, 0x7fffffff)
                                .toInt();
                        final maxGoalNeed =
                            (goal.targetAmount -
                                    goal.currentAmount +
                                    (_savedGoalAllocationAmounts[goal.id] ?? 0))
                                .clamp(0, 0x7fffffff)
                                .toInt();
                        final maxAllocation =
                            maxSavingsForThisGoal < maxGoalNeed
                            ? maxSavingsForThisGoal
                            : maxGoalNeed;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _GoalCard(
                            title: goal.name,
                            amount: amount,
                            target: target,
                            progress: progress,
                            canTransfer: amount > 0 && goals.length > 1,
                            onTransfer: () => transferGoalSavings(
                              sourceGoalId: goal.id,
                              sourceGoalName: goal.name,
                              sourceBalance: amount,
                            ),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => GoalProgressScreen(
                                  name: goal.name,
                                  userName: displayName,
                                  target: target,
                                  saved: amount,
                                  deadline: goal.deadline,
                                ),
                              ),
                            ),
                            onDelete: () async {
                              final confirmed = await showDialog<bool>(
                                context: context,
                                builder: (dialogContext) => AlertDialog(
                                  backgroundColor: Colors.white,
                                  elevation: 0,
                                  insetPadding: const EdgeInsets.symmetric(
                                    horizontal: 28,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  titlePadding: const EdgeInsets.fromLTRB(
                                    22,
                                    20,
                                    22,
                                    8,
                                  ),
                                  contentPadding: const EdgeInsets.fromLTRB(
                                    22,
                                    0,
                                    22,
                                    8,
                                  ),
                                  actionsPadding: const EdgeInsets.fromLTRB(
                                    16,
                                    0,
                                    16,
                                    16,
                                  ),

                                  title: const Text(
                                    'Delete Goal?',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),

                                  content: SizedBox(
                                    width: 300,
                                    child: Text(
                                      'Goal "${goal.name}" and its related allocation '
                                      'contributions will be deleted.',
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 11,
                                        height: 1.5,
                                        color: Color(0xFF68756D),
                                      ),
                                    ),
                                  ),

                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(dialogContext, false),
                                      child: const Text(
                                        'Cancel',
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),

                                    FilledButton(
                                      onPressed: () =>
                                          Navigator.pop(dialogContext, true),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.error,
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 22,
                                          vertical: 12,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                      ),
                                      child: const Text(
                                        'Delete',
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );

                              if (confirmed != true) return;
                              try {
                                await ref
                                    .read(goalsProvider.notifier)
                                    .deleteGoal(id: goal.id);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Goal successfully deleted.'),
                                  ),
                                );
                              } catch (error) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      error.toString().replaceFirst(
                                        'Exception: ',
                                        '',
                                      ),
                                    ),
                                  ),
                                );
                              }
                            },
                            plannedAmount: _goalAllocationAmounts[goal.id] ?? 0,
                            maxAllocation: maxAllocation,
                            onSetAllocation: () {
                              _showGoalAllocationDialog(
                                goalId: goal.id,
                                goalName: goal.name,
                                currentAmount:
                                    _goalAllocationAmounts[goal.id] ?? 0,
                                maxSavingsAllocation: maxSavingsForThisGoal,
                                maxGoalAmount: maxGoalNeed,
                                savingsPool: savingsPool,
                              );
                            },
                            onEdit: () async {
                              final controllerName = TextEditingController(
                                text: goal.name,
                              );
                              final controllerTarget = TextEditingController(
                                text: goal.targetAmount.toString(),
                              );
                              var selectedDate =
                                  DateTime.tryParse(goal.deadline) ??
                                  DateTime.now().add(const Duration(days: 365));

                              final confirmed = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => StatefulBuilder(
                                  builder: (ctx, setDialogState) => AlertDialog(
                                    backgroundColor: const Color(0xFFF8FAF8),
                                    surfaceTintColor: Colors.transparent,
                                    elevation: 8,
                                    insetPadding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                    titlePadding: const EdgeInsets.fromLTRB(
                                      22,
                                      24,
                                      22,
                                      8,
                                    ),
                                    contentPadding: const EdgeInsets.fromLTRB(
                                      22,
                                      8,
                                      22,
                                      12,
                                    ),
                                    actionsPadding: const EdgeInsets.fromLTRB(
                                      22,
                                      4,
                                      22,
                                      20,
                                    ),

                                    title: const Text(
                                      'Edit Goal',
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 19,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF0B2B16),
                                        letterSpacing: -0.3,
                                      ),
                                    ),

                                    content: SizedBox(
                                      width: 300,
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          // GOAL NAME
                                          TextField(
                                            controller: controllerName,
                                            style: const TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                              color: Color(0xFF1A241D),
                                            ),
                                            decoration: InputDecoration(
                                              labelText: 'Goal Name',
                                              labelStyle: const TextStyle(
                                                fontFamily: 'Inter',
                                                fontSize: 12,
                                                color: Color(0xFF68756D),
                                              ),
                                              filled: true,
                                              fillColor: Colors.white,
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 14,
                                                    vertical: 16,
                                                  ),
                                              enabledBorder: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                borderSide: const BorderSide(
                                                  color: Color(0xFFDCE4DE),
                                                ),
                                              ),
                                              focusedBorder: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                borderSide: const BorderSide(
                                                  color: Color(0xFF0B2B16),
                                                  width: 1.3,
                                                ),
                                              ),
                                            ),
                                          ),

                                          const SizedBox(height: 12),

                                          // TARGET AMOUNT
                                          TextField(
                                            controller: controllerTarget,
                                            keyboardType: TextInputType.number,
                                            inputFormatters: [
                                              FilteringTextInputFormatter
                                                  .digitsOnly,
                                            ],
                                            style: const TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                              color: Color(0xFF1A241D),
                                            ),
                                            decoration: InputDecoration(
                                              labelText: 'Target Amount',
                                              labelStyle: const TextStyle(
                                                fontFamily: 'Inter',
                                                fontSize: 12,
                                                color: Color(0xFF68756D),
                                              ),
                                              filled: true,
                                              fillColor: Colors.white,
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 14,
                                                    vertical: 16,
                                                  ),
                                              enabledBorder: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                borderSide: const BorderSide(
                                                  color: Color(0xFFDCE4DE),
                                                ),
                                              ),
                                              focusedBorder: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                borderSide: const BorderSide(
                                                  color: Color(0xFF0B2B16),
                                                  width: 1.3,
                                                ),
                                              ),
                                            ),
                                          ),

                                          const SizedBox(height: 12),

                                          // TARGET DATE
                                          InkWell(
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                            onTap: () async {
                                              final picked =
                                                  await showDatePicker(
                                                    context: ctx,
                                                    initialDate: selectedDate,
                                                    firstDate: DateTime.now(),
                                                    lastDate: DateTime.now()
                                                        .add(
                                                          const Duration(
                                                            days: 3650,
                                                          ),
                                                        ),
                                                  );

                                              if (picked != null) {
                                                setDialogState(
                                                  () => selectedDate = picked,
                                                );
                                              }
                                            },
                                            child: Container(
                                              width: double.infinity,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 14,
                                                    vertical: 16,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                border: Border.all(
                                                  color: const Color(
                                                    0xFFDCE4DE,
                                                  ),
                                                ),
                                              ),
                                              child: Row(
                                                children: [
                                                  const Icon(
                                                    Icons
                                                        .calendar_today_outlined,
                                                    size: 19,
                                                    color: Color(0xFF0B2B16),
                                                  ),
                                                  const SizedBox(width: 12),
                                                  Expanded(
                                                    child: Text(
                                                      '${selectedDate.day.toString().padLeft(2, '0')}/'
                                                      '${selectedDate.month.toString().padLeft(2, '0')}/'
                                                      '${selectedDate.year}',
                                                      style: const TextStyle(
                                                        fontFamily: 'Inter',
                                                        fontSize: 13,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        color: Color(
                                                          0xFF1A241D,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  const Icon(
                                                    Icons.expand_more_rounded,
                                                    color: Color(0xFF68756D),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, false),
                                        style: TextButton.styleFrom(
                                          foregroundColor: const Color(
                                            0xFF0B2B16,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 12,
                                          ),
                                        ),
                                        child: const Text(
                                          'Cancel',
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),

                                      FilledButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, true),
                                        style: FilledButton.styleFrom(
                                          backgroundColor: const Color(
                                            0xFF0B2B16,
                                          ),
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 22,
                                            vertical: 12,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                          ),
                                        ),
                                        child: const Text(
                                          'Save',
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                              if (confirmed == true &&
                                  controllerName.text.trim().isNotEmpty) {
                                if (!context.mounted) return;
                                final targetValue =
                                    int.tryParse(
                                      controllerTarget.text.trim(),
                                    ) ??
                                    goal.targetAmount;
                                if (targetValue <= 0 ||
                                    targetValue < goal.currentAmount) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Target minimal Rp${_rupiah(goal.currentAmount)}',
                                      ),
                                    ),
                                  );
                                  return;
                                }
                                try {
                                  await ref
                                      .read(goalsProvider.notifier)
                                      .updateGoal(
                                        id: goal.id,
                                        name: controllerName.text.trim(),
                                        targetAmount: targetValue,
                                        deadline: selectedDate
                                            .toIso8601String()
                                            .substring(0, 10),
                                      );
                                } catch (error) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        error.toString().replaceFirst(
                                          'Exception: ',
                                          '',
                                        ),
                                      ),
                                    ),
                                  );
                                }
                              }
                              controllerName.dispose();
                              controllerTarget.dispose();
                            },
                          ),
                        );
                      }),
                    if (goals.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      FilledButton.icon(
                        onPressed:
                            goals.any(
                                  (goal) =>
                                      (_goalAllocationAmounts[goal.id] ?? 0) !=
                                      (_savedGoalAllocationAmounts[goal.id] ??
                                          0),
                                ) &&
                                !_isSavingAllocation
                            ? () => _saveGoalAllocations(savingsPool)
                            : null,
                        icon: _isSavingAllocation
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.check_rounded),
                        label: Text(
                          _isSavingAllocation
                              ? 'Saving...'
                              : 'Save Allocation · Rp${_rupiah(_totalGoalAllocation)}',
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: const Color(0xFFE5EBE6),
                          disabledForegroundColor: AppColors.textSecondary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class GoalProgressScreen extends StatelessWidget {
  final String name;
  final String userName;
  final int target;
  final int saved;
  final String deadline;

  const GoalProgressScreen({
    super.key,
    required this.name,
    required this.userName,
    required this.target,
    required this.saved,
    required this.deadline,
  });

  @override
  Widget build(BuildContext context) {
    final progress = target <= 0 ? 0.0 : (saved / target).clamp(0.0, 1.0);
    final percentage = (progress * 100).round();
    final remaining = (target - saved).clamp(0, target);

    final parsedDeadline = DateTime.tryParse(deadline);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final daysRemaining = parsedDeadline != null
        ? parsedDeadline.difference(today).inDays
        : 0;
    final effectiveDays = daysRemaining > 0 ? daysRemaining : 1;
    final monthsRemaining = (effectiveDays / 30).ceil();
    final daily = remaining <= 0 ? 0 : (remaining / effectiveDays).ceil();

    return Scaffold(
      backgroundColor: AppColors.background,
      extendBodyBehindAppBar: true,

      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.80),
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withValues(alpha: 0.40),
                  ),
                ),
              ),
              child: CelenganceHeader(
                name: userName,
                backgroundColor: Colors.transparent,
              ),
            ),
          ),
        ),
      ),

      body: AppBackground(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            MediaQuery.paddingOf(context).top + 80,
            20,
            30,
          ),
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: AppColors.primary,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),

                const SizedBox(width: 10),

                const Expanded(
                  child: Text(
                    'Goal Progress',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 6),

            const Text(
              'Track your savings and stay on target.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 16),

            // ------------------------------------------------------------
            // GOAL SUMMARY
            // ------------------------------------------------------------
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),

              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),

                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0D0C3C31),
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ],
              ),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  // GOAL INFORMATION
                  Row(
                    children: [
                      Container(
                        width: 82,
                        height: 82,

                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF2EB),
                          borderRadius: BorderRadius.circular(16),
                        ),

                        child: Icon(
                          _goalIcon(name),
                          color: AppColors.emerald,
                          size: 36,
                        ),
                      ),

                      const SizedBox(width: 14),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,

                          children: [
                            Text(
                              name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,

                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),

                            const SizedBox(height: 6),

                            Text(
                              parsedDeadline == null
                                  ? 'No deadline set'
                                  : daysRemaining > 0
                                  ? '$daysRemaining days remaining'
                                  : daysRemaining == 0
                                  ? 'Due today'
                                  : 'Deadline passed',

                              style: const TextStyle(
                                color: _muted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 8),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),

                        decoration: BoxDecoration(
                          color: AppColors.mint,
                          borderRadius: BorderRadius.circular(12),
                        ),

                        child: Text(
                          '$percentage%',

                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 22),

                  const Text(
                    'Total Saved',

                    style: TextStyle(
                      color: _muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  const SizedBox(height: 6),

                  // SAVED AND TARGET AMOUNT
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,

                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,

                      children: [
                        Text(
                          'Rp${_rupiah(saved)}',

                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                          ),
                        ),

                        const SizedBox(width: 8),

                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),

                          child: Text(
                            '/ Rp${_rupiah(target)}',

                            style: const TextStyle(color: _muted, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // GOAL PROGRESS BAR
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),

                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      color: AppColors.emerald,
                      backgroundColor: AppColors.softPink,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '$percentage% complete',

                          style: const TextStyle(color: _muted, fontSize: 10),
                        ),
                      ),

                      const SizedBox(width: 8),

                      Expanded(
                        child: Text(
                          'Rp${_rupiah(remaining)} remaining',
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ------------------------------------------------------------
            // SAVING TIPS
            // ------------------------------------------------------------
            Container(
              padding: const EdgeInsets.all(17),

              decoration: BoxDecoration(
                color: const Color(0xFFFCE5EB),
                borderRadius: BorderRadius.circular(20),

                border: Border.all(color: AppColors.softPink),
              ),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        color: Color(0xFFC34D70),
                        size: 20,
                      ),

                      SizedBox(width: 8),

                      Text(
                        'Saving Tips',

                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  _SavingTip(
                    icon: Icons.savings_outlined,

                    text: remaining <= 0
                        ? 'Congratulations! You have reached your saving target.'
                        : parsedDeadline == null
                        ? 'Set a deadline to calculate your daily saving target.'
                        : daysRemaining <= 0
                        ? 'Review your deadline and adjust your saving plan.'
                        : 'Save around Rp${_rupiah(daily)} per day to reach your goal on time.',
                  ),

                  const SizedBox(height: 12),

                  const _SavingTip(
                    icon: Icons.subscriptions_outlined,
                    text: 'Review unnecessary subscriptions and recurring expenses.',
                  ),

                  const SizedBox(height: 12),

                  const _SavingTip(
                    icon: Icons.restaurant_outlined,
                    text: 'Reduce eating out and redirect the difference to this goal.',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ------------------------------------------------------------
            // BALANCE CHART
            // ------------------------------------------------------------
            Container(
              height: 240,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Balance',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: _ink,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F6F3),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Text(
                          parsedDeadline == null
                              ? 'No Deadline'
                              : daysRemaining <= 0
                              ? 'Deadline Reached'
                              : '$monthsRemaining ${monthsRemaining == 1 ? 'Month' : 'Months'}',
                          style: const TextStyle(
                            fontSize: 9,
                            color: _muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  Expanded(
                    child: LineChart(
                      LineChartData(
                        minY: 0,
                        maxY: target <= 0 ? 1 : target.toDouble(),
                        gridData: const FlGridData(
                          show: true,
                          drawVerticalLine: false,
                        ),
                        borderData: FlBorderData(show: false),
                        titlesData: const FlTitlesData(show: false),
                        lineTouchData: const LineTouchData(enabled: false),
                        lineBarsData: [
                          LineChartBarData(
                            spots: [
                              FlSpot(0, saved.toDouble()),
                              FlSpot(1, saved + remaining * 0.2),
                              FlSpot(2, saved + remaining * 0.4),
                              FlSpot(3, saved + remaining * 0.6),
                              FlSpot(4, saved + remaining * 0.8),
                              FlSpot(5, target.toDouble()),
                            ],
                            isCurved: false,
                            color: AppColors.emerald,
                            barWidth: 3,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true,
                              color: AppColors.mint.withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    parsedDeadline == null || daysRemaining <= 0
                        ? 'Illustrative path from current savings to your target.'
                        : 'Estimated balance growth if you follow your saving plan.',

                    style: const TextStyle(
                      fontSize: 10,
                      color: _muted,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ------------------------------------------------------------
            // SAVINGS HISTORY
            // ------------------------------------------------------------
            Container(
              padding: const EdgeInsets.all(16),

              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),

                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0D0C3C31),
                    blurRadius: 16,
                    offset: Offset(0, 5),
                  ),
                ],
              ),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  const Text(
                    'Savings Summary',

                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),

                  const SizedBox(height: 14),

                  _HistoryItem(
                    date: 'All Time',
                    time: 'Accumulated Savings',
                    description: 'Total Savings',
                    amount: 'Rp${_rupiah(saved)}',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ------------------------------------------------------------
            // LAST UPDATE
            // ------------------------------------------------------------
            const Row(
              children: [
                Icon(Icons.update_rounded, size: 15, color: _muted),
                SizedBox(width: 6),
                Text(
                  'Based on available savings data',
                  style: TextStyle(
                    fontSize: 10,
                    color: _muted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SavingTip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _SavingTip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, color: const Color(0xFFC34D70), size: 16),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 11, height: 1.45, color: _ink),
          ),
        ),
      ],
    );
  }
}

class _HistoryItem extends StatelessWidget {
  final String date;
  final String time;
  final String description;
  final String amount;

  const _HistoryItem({
    required this.date,
    required this.time,
    required this.description,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9F7),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),

              boxShadow: const [
                BoxShadow(
                  color: Color(0x0D0C3C31),
                  blurRadius: 16,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: const Icon(Icons.savings_outlined, color: _forest, size: 16),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$date · $time',
                  style: const TextStyle(fontSize: 9, color: _muted),
                ),
              ],
            ),
          ),
          Text(
            amount,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: _forest,
            ),
          ),
        ],
      ),
    );
  }
}

class _SavingsAllocationPanel extends StatelessWidget {
  final int netCashflow;
  final double? savingsPercentage;
  final int? allocation;
  final int? remaining;
  final int assigned;
  final String? error;

  const _SavingsAllocationPanel({
    required this.netCashflow,
    required this.savingsPercentage,
    required this.allocation,
    required this.remaining,
    required this.assigned,
    required this.error,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: const Color(0xFFFCE5EB),
        borderRadius: BorderRadius.circular(20),

        border: Border.all(color: AppColors.softPink),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                color: Color(0xFFC34D70),
                size: 20,
              ),

              const SizedBox(width: 8),

              const Expanded(
                child: Text(
                  'AI Savings Allocation',

                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

              if (savingsPercentage != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),

                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(20),
                  ),

                  child: Text(
                    '${savingsPercentage!.toStringAsFixed(0)}% Savings',

                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFFB74562),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 18),

          if (error != null)
            const Text(
              'Savings allocation is currently unavailable.',

              style: TextStyle(color: Color(0xFF725861), fontSize: 12),
            )
          else if (allocation != null && remaining != null) ...[
            _allocationRow('Recommended Savings', allocation!),

            const SizedBox(height: 12),

            _allocationRow('Allocated to Goals', assigned),

            const SizedBox(height: 12),

            _allocationRow('Remaining Allocation', remaining!),
          ] else
            const LinearProgressIndicator(
              minHeight: 3,
              color: AppColors.pink,
              backgroundColor: AppColors.softPink,
            ),
        ],
      ),
    );
  }

  Widget _allocationRow(String label, int amount) {
    return Row(
      children: [
        Expanded(
          flex: 5,

          child: Text(
            label,

            style: const TextStyle(fontSize: 11, color: Color(0xFF725861)),
          ),
        ),

        const SizedBox(width: 8),

        Expanded(
          flex: 4,

          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,

            child: Text(
              'Rp ${_rupiah(amount)}',

              style: const TextStyle(
                fontSize: 13,
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BalancePanel extends StatefulWidget {
  final int availableBalance;
  final int netCashflow;
  final int lockedInGoals;

  const _BalancePanel({
    required this.availableBalance,
    required this.netCashflow,
    required this.lockedInGoals,
  });

  @override
  State<_BalancePanel> createState() => _BalancePanelState();
}

class _BalancePanelState extends State<_BalancePanel> {
  bool _isBalanceVisible = true;

  String _displayAmount(int amount) {
    return _isBalanceVisible ? 'Rp ${_rupiah(amount)}' : 'Rp ••••••••';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.emerald],
        ),

        borderRadius: BorderRadius.circular(22),

        boxShadow: const [
          BoxShadow(
            color: Color(0x260C3C31),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: AppColors.mint,
                size: 21,
              ),

              const SizedBox(width: 9),

              const Expanded(
                child: Text(
                  'Available Balance',
                  style: TextStyle(
                    color: AppColors.mint,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

              IconButton(
                tooltip: _isBalanceVisible ? 'Hide Balance' : 'Show Balance',

                onPressed: () {
                  setState(() {
                    _isBalanceVisible = !_isBalanceVisible;
                  });
                },

                icon: Icon(
                  _isBalanceVisible
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.mint,
                  size: 21,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,

            child: Text(
              _displayAmount(widget.availableBalance),

              style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.8,
              ),
            ),
          ),

          const SizedBox(height: 14),

          Divider(color: Colors.white.withValues(alpha: 0.18)),

          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: _balanceDetail('Total Balance', widget.netCashflow),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: _balanceDetail('Saved in Goals', widget.lockedInGoals),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _balanceDetail(String label, int amount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(
          label,

          style: const TextStyle(color: AppColors.mint, fontSize: 11),
        ),

        const SizedBox(height: 5),

        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,

          child: Text(
            _displayAmount(amount),

            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _GoalCard extends StatelessWidget {
  final String title;
  final int amount;
  final int target;
  final double progress;
  final VoidCallback onTap;
  final int plannedAmount;
  final int maxAllocation;
  final VoidCallback onSetAllocation;
  final bool canTransfer;
  final VoidCallback onTransfer;
  final Future<void> Function()? onDelete;
  final Future<void> Function()? onEdit;

  const _GoalCard({
    required this.title,
    required this.amount,
    required this.target,
    required this.progress,
    required this.onTap,
    required this.plannedAmount,
    required this.maxAllocation,
    required this.onSetAllocation,
    required this.canTransfer,
    required this.onTransfer,
    this.onDelete,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = (progress * 100).round();

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),

        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0C3C31),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),

      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,

        child: InkWell(
          onTap: onTap,

          child: Padding(
            padding: const EdgeInsets.all(14),

            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,

                  children: [
                    // GOAL THUMBNAIL
                    Container(
                      width: 84,
                      height: 84,

                      decoration: BoxDecoration(
                        color: const Color(0xFFEDF3ED),
                        borderRadius: BorderRadius.circular(15),
                      ),

                      child: Icon(
                        _goalIcon(title),
                        color: AppColors.emerald,
                        size: 36,
                      ),
                    ),

                    const SizedBox(width: 13),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [
                          // GOAL TITLE AND MENU
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,

                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),

                              PopupMenuButton<String>(
                                tooltip: 'Goal Options',
                                padding: EdgeInsets.zero,
                                color: Colors.white,

                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),

                                icon: const Icon(
                                  Icons.more_vert_rounded,
                                  size: 20,
                                  color: _muted,
                                ),

                                onSelected: (value) async {
                                  if (value == 'transfer') {
                                    onTransfer();
                                  }

                                  if (value == 'edit' && onEdit != null) {
                                    await onEdit!();
                                  }

                                  if (value == 'delete' && onDelete != null) {
                                    await onDelete!();
                                  }
                                },

                                itemBuilder: (context) => [
                                  if (canTransfer)
                                    const PopupMenuItem(
                                      value: 'transfer',
                                      child: Text('Transfer Funds'),
                                    ),

                                  if (onEdit != null)
                                    const PopupMenuItem(
                                      value: 'edit',
                                      child: Text('Edit Goal'),
                                    ),

                                  if (onDelete != null)
                                    const PopupMenuItem(
                                      value: 'delete',

                                      child: Text(
                                        'Delete Goal',

                                        style: TextStyle(
                                          color: AppColors.error,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),

                          // PROGRESS LABEL
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Goal Progress',

                                  style: TextStyle(color: _muted, fontSize: 10),
                                ),
                              ),

                              Text(
                                '$percentage%',

                                style: const TextStyle(
                                  color: AppColors.emerald,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 7),

                          // PROGRESS BAR
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),

                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 6,
                              color: AppColors.primary,
                              backgroundColor: const Color(0xFFE6EEE6),
                            ),
                          ),

                          const SizedBox(height: 10),

                          // SAVED AND TARGET AMOUNT
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,

                            child: Row(
                              children: [
                                Text(
                                  'Rp${_rupiah(amount)}',

                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),

                                const SizedBox(width: 5),

                                Text(
                                  '/ Rp${_rupiah(target)}',

                                  style: const TextStyle(
                                    color: _muted,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                const Divider(color: Color(0xFFE8EEE8), height: 1),

                const SizedBox(height: 12),

                // MONTHLY ALLOCATION
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [
                          const Text(
                            'Monthly Allocation',

                            style: TextStyle(color: _muted, fontSize: 10),
                          ),

                          const SizedBox(height: 4),

                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,

                            child: Text(
                              'Rp${_rupiah(plannedAmount)}',

                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),

                          const SizedBox(height: 3),

                          Text(
                            'Max. Rp${_rupiah(maxAllocation)}',

                            style: const TextStyle(color: _muted, fontSize: 9),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 10),

                    FilledButton.icon(
                      onPressed: onSetAllocation,

                      icon: const Icon(Icons.edit_outlined, size: 14),

                      label: const Text(
                        'Set Amount',

                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFFCE5EB),

                        foregroundColor: const Color(0xFFB74562),

                        elevation: 0,

                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),

                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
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
    );
  }
}
