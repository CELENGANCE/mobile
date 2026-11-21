import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

import '../providers/app_providers.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../widgets/celengance_header.dart';
import 'goal_input_screen.dart';

const _forest = Color(0xFF0B2B16);
const _sage = Color(0xFF73D785);
const _ink = Color(0xFF0B2B16);
const _muted = Color(0xFF667085);
const _line = Color(0xFFE4EAE5);

String _rupiah(int amount) => amount.toString().replaceAllMapped(
  RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
  (match) => '${match[1]}.',
);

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
  int? _remainingSavingsAmount;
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
      final usedAmount = initialAllocations.values.fold<int>(
        0,
        (total, amount) => total + amount,
      );
      final allocatedAmount = (savings['amount'] as num).round();
      final remaining = allocation['remaining_savings_amount'];

      if (!mounted) return;
      setState(() {
        _monthlySavingsAllocation = allocatedAmount;
        _remainingSavingsAmount = remaining is num
            ? remaining.round()
            : (allocatedAmount - usedAmount).clamp(0, allocatedAmount);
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

  void _updateGoalAllocation(int goalId, int amount) {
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
      ((_monthlySavingsAllocation ?? 0) - otherAllocations)
          .clamp(0, 0x7fffffff)
          .toInt(),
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
  }) async {
    final controller = TextEditingController(text: currentAmount.toString());
    String? inputError;
    final amount = await showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Atur nominal · $goalName'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sisa alokasi AI setelah goal lain: '
                'Rp${_rupiah(maxSavingsAllocation)}',
              ),
              const SizedBox(height: 6),
              Text('Batas alokasi goal: Rp${_rupiah(maxGoalAmount)}'),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: 'Nominal alokasi',
                  prefixText: 'Rp ',
                  helperText:
                      'Maksimal Rp${_rupiah(maxSavingsAllocation < maxGoalAmount ? maxSavingsAllocation : maxGoalAmount)}',
                  errorText: inputError,
                ),
                onChanged: (value) {
                  final parsed = int.tryParse(value);
                  setDialogState(() {
                    if (parsed != null && parsed > maxSavingsAllocation) {
                      inputError = 'Nominal melebihi savings allocation.';
                    } else if (parsed != null && parsed > maxGoalAmount) {
                      inputError = 'Nominal melebihi batas goal.';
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
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final parsed = int.tryParse(controller.text.trim());
                if (parsed == null) {
                  setDialogState(
                    () => inputError =
                        'Masukkan nominal, gunakan 0 untuk menghapus.',
                  );
                  return;
                }
                if (parsed > maxSavingsAllocation) {
                  setDialogState(
                    () => inputError = 'Nominal melebihi savings allocation.',
                  );
                  return;
                }
                if (parsed > maxGoalAmount) {
                  setDialogState(
                    () => inputError = 'Nominal melebihi batas goal.',
                  );
                  return;
                }
                Navigator.pop(dialogContext, parsed);
              },
              child: const Text('Terapkan'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();

    if (amount != null && mounted) {
      _updateGoalAllocation(goalId, amount);
    }
  }

  Future<void> _saveGoalAllocations() async {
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
    final available = _monthlySavingsAllocation;
    if (available == null || totalAmount > available) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nominal melebihi savings allocation')),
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
        _remainingSavingsAmount = (response['remaining_savings_amount'] as num)
            .round();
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
      for (final goal in updatedGoals) {
        final target =
            int.tryParse(goal['target_amount']?.toString() ?? '') ?? 0;
        final current =
            int.tryParse(goal['current_amount']?.toString() ?? '') ?? 0;
        final name = goal['name']?.toString() ?? 'Target Tabungan';
        if (target > 0 && current >= target) {
          await NotificationService.instance.add(
            title: 'Target tercapai',
            body:
                'Selamat! Target tabungan $name sebesar Rp${_rupiah(target)} telah tercapai.',
            category: 'Target Tabungan',
            action: 'savings_goals',
          );
        }
      }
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

  Future<void> setGoalSavings({
    required int goalId,
    required String goalName,
    required int targetAmount,
    required int currentAmount,
  }) async {
    final available = _remainingSavingsAmount;
    if (available == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_allocationError ?? 'Alokasi savings belum tersedia.'),
        ),
      );
      return;
    }
    if (available <= 0) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          content: const Text('Tidak ada savings tersisa untuk bulan ini.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final controller = TextEditingController();
    final amount = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Atur tabungan · $goalName'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Savings tersedia bulan ini: Rp${_rupiah(available)}'),
            const SizedBox(height: 8),
            Text('Sisa target: Rp${_rupiah(targetAmount - currentAmount)}'),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Nominal yang disimpan',
                prefixText: 'Rp ',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = int.tryParse(
                controller.text.replaceAll('.', '').replaceAll(',', '').trim(),
              );
              if (parsed == null || parsed <= 0) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('Masukkan nominal lebih dari Rp0.'),
                  ),
                );
                return;
              }
              Navigator.pop(dialogContext, parsed);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (amount == null || !mounted) return;
    if (amount > available) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          content: const Text('Nominal melebihi savings allocation'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }
    if (amount > targetAmount - currentAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nominal melebihi sisa target goal.')),
      );
      return;
    }

    try {
      final remaining = await ApiService.depositToGoal(
        goalId: goalId,
        amount: amount,
      );
      await ref.read(goalsProvider.notifier).loadFromApi();
      if (!mounted) return;
      setState(() => _remainingSavingsAmount = remaining);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tabungan $goalName berhasil diperbarui.')),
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

  Future<void> transferGoalSavings({
    required int sourceGoalId,
    required String sourceGoalName,
    required int sourceBalance,
  }) async {
    final availableGoals = ref
        .read(goalsProvider)
        .where((goal) => goal.id != sourceGoalId)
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
          title: const Text('Pindah dana antar-goal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Dari $sourceGoalName · saldo Rp${_rupiah(sourceBalance)}'),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: targetGoalId,
                decoration: const InputDecoration(labelText: 'Goal tujuan'),
                items: availableGoals
                    .map(
                      (goal) => DropdownMenuItem(
                        value: goal.id,
                        child: Text(
                          '${goal.name} · sisa Rp${_rupiah(goal.targetAmount - goal.currentAmount)}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => targetGoalId = value);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Nominal yang dipindahkan',
                  prefixText: 'Rp ',
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Total tabungan dan alokasi AI tidak berubah.',
                style: TextStyle(fontSize: 11, color: _muted),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final amount = int.tryParse(
                  controller.text
                      .replaceAll('.', '')
                      .replaceAll(',', '')
                      .trim(),
                );
                if (amount == null || amount <= 0) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('Masukkan nominal lebih dari Rp0.'),
                    ),
                  );
                  return;
                }
                Navigator.pop(dialogContext, {
                  'goal_id': targetGoalId,
                  'amount': amount,
                });
              },
              child: const Text('Pindahkan'),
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
        const SnackBar(content: Text('Nominal melebihi saldo goal ini.')),
      );
      return;
    }
    if (amount > target.targetAmount - target.currentAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nominal melebihi sisa target goal tujuan.'),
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
          content: Text('Rp${_rupiah(amount)} dipindahkan ke ${target.name}.'),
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
    final saved = (totalIncome - totalExpense).clamp(0, 1000000000);
    final displayName = name.isEmpty ? 'Amril' : name;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F4),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(goalsProvider.notifier).loadFromApi();
          await ref.read(transactionsProvider.notifier).loadFromApi();
          await _loadSavingsAllocation();
        },
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              sliver: SliverList.list(
                children: [
                  CelenganceHeader(name: name),
                  const SizedBox(height: 26),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hello, $displayName',
                        style: const TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                          color: _forest,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Turn dreams into balance',
                        style: TextStyle(
                          fontSize: 13,
                          color: _muted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 22),

                  _BalancePanel(amount: saved),

                  const SizedBox(height: 28),
                  _SavingsAllocationPanel(
                    allocation: _monthlySavingsAllocation,
                    remaining:
                        ((_monthlySavingsAllocation ?? 0) -
                                _totalGoalAllocation)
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
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: _ink,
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
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: const Text(
                          'New Goal',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: _sage,
                          foregroundColor: _forest,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 10,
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
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _line),
                      ),
                      child: const Text(
                        'No goals yet. Create your first goal and start saving',
                        style: TextStyle(fontSize: 12, color: _muted),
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
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _GoalCard(
                          title: goal.name,
                          amount: amount,
                          target: target,
                          progress: progress,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => GoalProgressScreen(
                                name: goal.name,
                                userName: displayName,
                                target: target,
                                saved: amount,
                                duration: 1,
                              ),
                            ),
                          ),
                          onDelete: () async {
                            await ref
                                .read(goalsProvider.notifier)
                                .deleteGoal(id: goal.id);
                          },
                          plannedAmount: _goalAllocationAmounts[goal.id] ?? 0,
                          maxAllocation:
                              [
                                (goal.targetAmount -
                                        goal.currentAmount +
                                        (_savedGoalAllocationAmounts[goal.id] ??
                                            0))
                                    .clamp(0, 0x7fffffff)
                                    .toInt(),
                                ((_monthlySavingsAllocation ?? 0) -
                                        (_totalGoalAllocation -
                                            (_goalAllocationAmounts[goal.id] ??
                                                0)))
                                    .clamp(0, 0x7fffffff)
                                    .toInt(),
                              ].reduce(
                                (left, right) => left < right ? left : right,
                              ),
                          onSetAllocation: () {
                            final otherAllocations =
                                _totalGoalAllocation -
                                (_goalAllocationAmounts[goal.id] ?? 0);
                            _showGoalAllocationDialog(
                              goalId: goal.id,
                              goalName: goal.name,
                              currentAmount:
                                  _goalAllocationAmounts[goal.id] ?? 0,
                              maxSavingsAllocation:
                                  ((_monthlySavingsAllocation ?? 0) -
                                          otherAllocations)
                                      .clamp(0, 0x7fffffff)
                                      .toInt(),
                              maxGoalAmount:
                                  (goal.targetAmount -
                                          goal.currentAmount +
                                          (_savedGoalAllocationAmounts[goal
                                                  .id] ??
                                              0))
                                      .clamp(0, 0x7fffffff)
                                      .toInt(),
                            );
                          },
                          onEdit: () async {
                            final controllerName = TextEditingController(
                              text: goal.name,
                            );
                            final controllerTarget = TextEditingController(
                              text: goal.targetAmount.toString(),
                            );
                            final date =
                                DateTime.tryParse(goal.deadline) ??
                                DateTime.now().add(const Duration(days: 365));
                            final pickedDate = await showDialog<DateTime>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Edit goal'),
                                content: SizedBox(
                                  width: 300,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextField(
                                        controller: controllerName,
                                        decoration: const InputDecoration(
                                          labelText: 'Goal name',
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      TextField(
                                        controller: controllerTarget,
                                        keyboardType: TextInputType.number,
                                        decoration: const InputDecoration(
                                          labelText: 'Target amount',
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      InkWell(
                                        onTap: () async {
                                          final selected = await showDatePicker(
                                            context: context,
                                            initialDate: date,
                                            firstDate: DateTime.now(),
                                            lastDate: DateTime.now().add(
                                              const Duration(days: 3650),
                                            ),
                                          );
                                          if (selected != null && ctx.mounted) {
                                            Navigator.pop(ctx, selected);
                                          }
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.calendar_today_outlined,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                '${date.day}/${date.month}/${date.year}',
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
                                    onPressed: () => Navigator.pop(ctx),
                                    child: const Text('Cancel'),
                                  ),
                                  FilledButton(
                                    onPressed: () {
                                      Navigator.pop(ctx, date);
                                    },
                                    child: const Text('Save'),
                                  ),
                                ],
                              ),
                            );
                            if (pickedDate != null &&
                                controllerName.text.trim().isNotEmpty) {
                              final targetValue =
                                  int.tryParse(
                                    controllerTarget.text
                                        .replaceAll('.', '')
                                        .trim(),
                                  ) ??
                                  goal.targetAmount;
                              await ref
                                  .read(goalsProvider.notifier)
                                  .updateGoal(
                                    id: goal.id,
                                    name: controllerName.text.trim(),
                                    targetAmount: targetValue,
                                    deadline: pickedDate
                                        .toIso8601String()
                                        .substring(0, 10),
                                  );
                            }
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
                                    (_savedGoalAllocationAmounts[goal.id] ?? 0),
                              ) &&
                              !_isSavingAllocation
                          ? _saveGoalAllocations
                          : null,
                      icon: _isSavingAllocation
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_rounded),
                      label: Text(
                        _isSavingAllocation
                            ? 'Menyimpan...'
                            : 'Simpan Alokasi · Rp${_rupiah(_totalGoalAllocation)}',
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: _sage,
                        foregroundColor: _forest,
                        disabledBackgroundColor: const Color(0xFFE5EBE6),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  const Text(
                    'Start with a goal',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Wrap(
                    spacing: 9,
                    runSpacing: 9,
                    children: [
                      _GoalIdea(icon: Icons.home_outlined, label: 'Home'),
                      _GoalIdea(
                        icon: Icons.directions_car_outlined,
                        label: 'Vehicle',
                      ),
                      _GoalIdea(
                        icon: Icons.health_and_safety_outlined,
                        label: 'Emergency Fund',
                      ),
                      _GoalIdea(
                        icon: Icons.flight_takeoff_rounded,
                        label: 'Travel',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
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
  final int duration;

  const GoalProgressScreen({
    super.key,
    required this.name,
    required this.userName,
    required this.target,
    required this.saved,
    required this.duration,
  });

  @override
  Widget build(BuildContext context) {
    final progress = target <= 0 ? 0.0 : (saved / target).clamp(0.0, 1.0);

    final percentage = (progress * 100).round();

    final remaining = (target - saved).clamp(0, target);

    final daily = duration <= 0 ? 0 : (remaining / (duration * 30)).round();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F4),
      appBar: CelenganceHeader(
        name: userName,
        action: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_rounded, color: _forest),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 30),
        children: [
          const Text(
            'Goal Progress',
            style: TextStyle(
              color: _forest,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          // ------------------------------------------------------------
          // GOAL SUMMARY
          // ------------------------------------------------------------
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _line),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.035),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F2E9),
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Icon(_goalIcon(name), color: _forest, size: 34),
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
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: _ink,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Goal Progress',
                            style: const TextStyle(
                              fontSize: 11,
                              color: _muted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '$percentage%',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _forest,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        'Rp${_rupiah(saved)}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: _forest,
                        ),
                      ),
                    ),
                    Text(
                      '/ Rp${_rupiah(target)}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: _muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 9,
                    color: _forest,
                    backgroundColor: const Color(0xFFE7EDE8),
                  ),
                ),

                const SizedBox(height: 9),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$percentage% complete',
                      style: const TextStyle(
                        fontSize: 10,
                        color: _muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Rp${_rupiah(remaining)} remaining',
                      style: const TextStyle(
                        fontSize: 10,
                        color: _ink,
                        fontWeight: FontWeight.w700,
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
              color: const Color(0xFFF0F7F0),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFDCE8DD)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded, color: _forest, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Saving Tips',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: _forest,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 13),

                _SavingTip(
                  icon: Icons.savings_outlined,
                  text:
                      'Save around Rp${_rupiah(daily)} per day to reach your goal faster.',
                ),

                const SizedBox(height: 9),

                const _SavingTip(
                  icon: Icons.subscriptions_outlined,
                  text: 'Review unnecessary subscriptions and recurring expenses.',
                ),

                const SizedBox(height: 9),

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
                      child: const Text(
                        'This Year ▾',
                        style: TextStyle(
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
                            FlSpot(1, saved + remaining * 0.16),
                            FlSpot(2, saved + remaining * 0.32),
                            FlSpot(3, saved + remaining * 0.50),
                            FlSpot(4, saved + remaining * 0.72),
                            FlSpot(5, target.toDouble()),
                          ],
                          isCurved: true,
                          color: _sage,
                          barWidth: 3,
                          dotData: const FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            color: const Color(0x3387B79A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 5),

                const Text(
                  'Estimated balance growth based on your saving target.',
                  style: TextStyle(fontSize: 9, color: _muted),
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
                        'Savings History',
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
                      child: const Text(
                        'This Month ▾',
                        style: TextStyle(
                          fontSize: 9,
                          color: _muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                _HistoryItem(
                  date: 'Sep 20',
                  time: '12:57 PM',
                  description: 'Saving contribution',
                  amount: saved > 0
                      ? 'Rp${_rupiah(saved > 100000 ? 100000 : saved)}'
                      : 'Rp0',
                ),

                const SizedBox(height: 10),

                _HistoryItem(
                  date: 'Sep 05',
                  time: '09:17 AM',
                  description: 'Saving contribution',
                  amount: saved > 38000 ? 'Rp38.000' : 'Rp0',
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ------------------------------------------------------------
          // LAST UPDATE
          // ------------------------------------------------------------
          Row(
            children: [
              const Icon(Icons.update_rounded, size: 15, color: _muted),
              const SizedBox(width: 6),
              Text(
                'Last updated · Today',
                style: const TextStyle(
                  fontSize: 10,
                  color: _muted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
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
          child: Icon(icon, color: _forest, size: 15),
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
            decoration: const BoxDecoration(
              color: Color(0xFFE4F0E6),
              shape: BoxShape.circle,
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
  final int? allocation;
  final int? remaining;
  final int assigned;
  final String? error;

  const _SavingsAllocationPanel({
    required this.allocation,
    required this.remaining,
    required this.assigned,
    required this.error,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'AI Savings Allocation',
            style: TextStyle(
              color: _ink,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          if (allocation != null && remaining != null) ...[
            _allocationRow('Alokasi bulan ini', allocation!),
            const SizedBox(height: 5),
            _allocationRow('Tersedia untuk goals', remaining!),
            const SizedBox(height: 5),
            _allocationRow('Total untuk goals', assigned),
          ] else if (error != null)
            Text(
              'Alokasi savings belum tersedia: $error',
              style: const TextStyle(fontSize: 11, color: _muted),
            )
          else
            const LinearProgressIndicator(minHeight: 2),
        ],
      ),
    );
  }

  Widget _allocationRow(String label, int amount) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 11, color: _muted),
          ),
        ),
        Text(
          'Rp${_rupiah(amount)}',
          style: const TextStyle(
            fontSize: 12,
            color: _forest,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _BalancePanel extends StatelessWidget {
  final int amount;

  const _BalancePanel({required this.amount});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 19, 20, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE8F2E9), Color(0xFFF3F7F3)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFDDE8DF)),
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
                  color: Colors.white.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: _forest,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'Current Balance',
                style: TextStyle(
                  fontSize: 12,
                  color: _muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            'Rp${_rupiah(amount)}',
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: _forest,
              letterSpacing: -0.6,
            ),
          ),

          const SizedBox(height: 10),

          const Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: _sage, size: 15),
              SizedBox(width: 6),
              Text(
                'Keep building your financial goals.',
                style: TextStyle(
                  fontSize: 11,
                  color: _forest,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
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
    this.onDelete,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = (progress * 100).round();

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _line),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3EB),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(_goalIcon(title), color: _forest, size: 29),
              ),

              const SizedBox(width: 13),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: _ink,
                            ),
                          ),
                        ),

                        PopupMenuButton<String>(
                          padding: EdgeInsets.zero,
                          icon: const Icon(
                            Icons.more_vert_rounded,
                            color: _muted,
                            size: 20,
                          ),
                          onSelected: (value) async {
                            if (value == 'edit' && onEdit != null) {
                              await onEdit!();
                            }

                            if (value == 'delete' && onDelete != null) {
                              await onDelete!();
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text('Edit goal'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete goal'),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 2),

                    Text(
                      '$percentage% completed',
                      style: const TextStyle(
                        fontSize: 10,
                        color: _sage,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 9),

                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        color: _sage,
                        backgroundColor: const Color(0xFFE8EEE9),
                      ),
                    ),

                    const SizedBox(height: 8),

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Rp${_rupiah(amount)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: _forest,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          'of Rp${_rupiah(target)}',
                          style: const TextStyle(fontSize: 10, color: _muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Alokasi bulan ini',
                            style: TextStyle(fontSize: 10, color: _muted),
                          ),
                        ),
                        Text(
                          'Rp${_rupiah(plannedAmount)}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: _forest,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: onSetAllocation,
                          icon: const Icon(Icons.edit_rounded, size: 15),
                          label: const Text('Atur nominal'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _forest,
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Maks. Rp${_rupiah(maxAllocation)}',
                            textAlign: TextAlign.end,
                            style: const TextStyle(fontSize: 9, color: _muted),
                          ),
                        ),
                      ],
                    ),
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

class _GoalIdea extends StatelessWidget {
  final IconData icon;
  final String label;

  const _GoalIdea({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: _line),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: _sage, size: 17),
        const SizedBox(width: 7),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: _ink,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}
