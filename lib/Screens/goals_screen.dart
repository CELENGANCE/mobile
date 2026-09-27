import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';

const _forest = Color(0xFF123B27);
const _sage = Color(0xFF87B79A);
const _ink = Color(0xFF26372D);
const _muted = Color(0xFF7E8B82);
const _line = Color(0xFFE4EAE5);

String _rupiah(int amount) => amount.toString().replaceAllMapped(
  RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
  (match) => '${match[1]}.',
);

class GoalsScreen extends ConsumerWidget {
  final String name;
  final String goal;
  final String price;
  final String duration;
  final String income;
  final VoidCallback? onOpenMenu;

  const GoalsScreen({
    super.key,
    required this.name,
    required this.goal,
    required this.price,
    required this.duration,
    required this.income,
    this.onOpenMenu,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
        },
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              sliver: SliverList.list(
                children: [
                  _TopBar(name: name, onOpenMenu: onOpenMenu),
                  const SizedBox(height: 26),
                  Text(
                    'Halo, $displayName',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: _forest,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Sedikit demi sedikit, tujuanmu makin dekat.',
                    style: TextStyle(fontSize: 13, color: _muted),
                  ),
                  const SizedBox(height: 24),
                  _BalancePanel(amount: saved),
                  const SizedBox(height: 25),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Tujuanmu',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: _ink,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => Navigator.pushNamed(context, '/goal-input'),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Tambah'),
                        style: TextButton.styleFrom(foregroundColor: _forest),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (goals.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _line),
                      ),
                      child: const Text(
                        'Belum ada goal yang dibuat. Tambahkan goal pertama untuk mulai menabung.',
                        style: TextStyle(fontSize: 12, color: _muted),
                      ),
                    )
                  else
                    ...goals.map((goal) {
                      final progress = goal.targetAmount == 0
                          ? 0.0
                          : (goal.currentAmount / goal.targetAmount).clamp(0.0, 1.0);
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
                                target: target,
                                saved: amount,
                                duration: 1,
                              ),
                            ),
                          ),
                          onDelete: () async {
                            await ref.read(goalsProvider.notifier).deleteGoal(id: goal.id);
                          },
                          onEdit: () async {
                            final controllerName = TextEditingController(text: goal.name);
                            final controllerTarget = TextEditingController(text: goal.targetAmount.toString());
                            final date = DateTime.tryParse(goal.deadline) ?? DateTime.now().add(const Duration(days: 365));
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
                                        decoration: const InputDecoration(labelText: 'Nama goal'),
                                      ),
                                      const SizedBox(height: 12),
                                      TextField(
                                        controller: controllerTarget,
                                        keyboardType: TextInputType.number,
                                        decoration: const InputDecoration(labelText: 'Target nominal'),
                                      ),
                                      const SizedBox(height: 12),
                                      InkWell(
                                        onTap: () async {
                                          final selected = await showDatePicker(
                                            context: context,
                                            initialDate: date,
                                            firstDate: DateTime.now(),
                                            lastDate: DateTime.now().add(const Duration(days: 3650)),
                                          );
                                          if (selected != null && ctx.mounted) {
                                            Navigator.pop(ctx, selected);
                                          }
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 10),
                                          child: Row(
                                            children: [
                                              const Icon(Icons.calendar_today_outlined),
                                              const SizedBox(width: 8),
                                              Text('${date.day}/${date.month}/${date.year}'),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
                                  FilledButton(
                                    onPressed: () {
                                      Navigator.pop(ctx, date);
                                    },
                                    child: const Text('Simpan'),
                                  ),
                                ],
                              ),
                            );
                            if (pickedDate != null && controllerName.text.trim().isNotEmpty) {
                              final targetValue = int.tryParse(controllerTarget.text.replaceAll('.', '').trim()) ?? goal.targetAmount;
                              await ref.read(goalsProvider.notifier).updateGoal(
                                id: goal.id,
                                name: controllerName.text.trim(),
                                targetAmount: targetValue,
                                deadline: pickedDate.toIso8601String().substring(0, 10),
                              );
                            }
                          },
                        ),
                      );
                    }),
                  const SizedBox(height: 20),
                  const Text(
                    'Mulai dari yang paling penting',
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
                      _GoalIdea(icon: Icons.home_outlined, label: 'Rumah'),
                      _GoalIdea(
                        icon: Icons.directions_car_outlined,
                        label: 'Kendaraan',
                      ),
                      _GoalIdea(
                        icon: Icons.health_and_safety_outlined,
                        label: 'Dana darurat',
                      ),
                      _GoalIdea(
                        icon: Icons.flight_takeoff_rounded,
                        label: 'Liburan',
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
  final int target;
  final int saved;
  final int duration;

  const GoalProgressScreen({
    super.key,
    required this.name,
    required this.target,
    required this.saved,
    required this.duration,
  });

  @override
  Widget build(BuildContext context) {
    final progress = target <= 0 ? 0.0 : (saved / target).clamp(0.0, 1.0);
    final remaining = (target - saved).clamp(0, target);
    final daily = duration <= 0 ? 0 : remaining ~/ (duration * 30);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F4),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F7F4),
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Progres tujuan',
          style: TextStyle(
            color: _forest,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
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
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE7F0E9),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.flag_rounded,
                        color: _forest,
                        size: 34,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: _ink,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Rp${_rupiah(saved)} terkumpul',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _forest,
                            ),
                          ),
                          Text(
                            'dari Rp${_rupiah(target)}',
                            style: const TextStyle(fontSize: 11, color: _muted),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${(progress * 100).round()}%',
                      style: const TextStyle(
                        color: _forest,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 9,
                    color: _sage,
                    backgroundColor: const Color(0xFFE9EEEA),
                  ),
                ),
                const SizedBox(height: 9),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Progres menabung',
                      style: TextStyle(fontSize: 11, color: _muted),
                    ),
                    Text(
                      'Sisa Rp${_rupiah(remaining)}',
                      style: const TextStyle(
                        fontSize: 11,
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
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F7F0),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFDCE8DD)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.lightbulb_outline_rounded,
                      color: _forest,
                      size: 19,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Tips menabung',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: _forest,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Sisihkan sekitar Rp${_rupiah(daily)} setiap hari untuk mengejar target dalam $duration bulan.',
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Atur transfer otomatis setelah menerima pemasukan agar konsisten.',
                  style: TextStyle(fontSize: 12, height: 1.5, color: _muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            height: 205,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Proyeksi tabungan',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: LineChart(
                    LineChartData(
                      minY: 0,
                      maxY: target <= 0 ? 1 : target.toDouble(),
                      gridData: const FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: null,
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: const FlTitlesData(show: false),
                      lineTouchData: const LineTouchData(enabled: false),
                      lineBarsData: [
                        LineChartBarData(
                          spots: [
                            FlSpot(0, saved.toDouble()),
                            FlSpot(1, saved + remaining * .18),
                            FlSpot(2, saved + remaining * .36),
                            FlSpot(3, saved + remaining * .56),
                            FlSpot(4, saved + remaining * .78),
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
                const SizedBox(height: 8),
                const Text(
                  'Estimasi jika menabung secara rutin',
                  style: TextStyle(fontSize: 10, color: _muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Aktivitas tujuan',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: _ink,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _line),
            ),
            child: Row(
              children: [
                const Icon(Icons.savings_outlined, color: _sage),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Belum ada setoran khusus untuk tujuan ini.',
                    style: TextStyle(fontSize: 12, color: _muted),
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

class _TopBar extends StatelessWidget {
  final String name;
  final VoidCallback? onOpenMenu;

  const _TopBar({required this.name, this.onOpenMenu});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton(
        tooltip: 'Buka menu',
        onPressed: onOpenMenu,
        icon: const Icon(Icons.menu_rounded, color: _forest),
      ),
      Container(
        width: 30,
        height: 30,
        decoration: const BoxDecoration(color: _forest, shape: BoxShape.circle),
        child: const Icon(Icons.savings_rounded, color: Colors.white, size: 17),
      ),
      const SizedBox(width: 8),
      const Text(
        'Celengance',
        style: TextStyle(
          color: _forest,
          fontSize: 14,
          fontWeight: FontWeight.w800,
        ),
      ),
      const Spacer(),
      CircleAvatar(
        radius: 16,
        backgroundColor: const Color(0xFFDDE8DF),
        child: Text(
          name.isEmpty ? 'A' : name[0].toUpperCase(),
          style: const TextStyle(
            color: _forest,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ],
  );
}

class _BalancePanel extends StatelessWidget {
  final int amount;

  const _BalancePanel({required this.amount});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: const Color(0xFFE8F1E9),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Saldo tersedia',
          style: TextStyle(fontSize: 12, color: _muted),
        ),
        const SizedBox(height: 7),
        Text(
          'Rp${_rupiah(amount)}',
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: _forest,
          ),
        ),
        const SizedBox(height: 13),
        const Row(
          children: [
            Icon(Icons.auto_awesome_rounded, color: _sage, size: 16),
            SizedBox(width: 6),
            Text(
              'Rencana kecil, hasil besar.',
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

class _GoalCard extends StatelessWidget {
  final String title;
  final int amount;
  final int target;
  final double progress;
  final VoidCallback onTap;
  final Future<void> Function()? onDelete;
  final Future<void> Function()? onEdit;

  const _GoalCard({
    required this.title,
    required this.amount,
    required this.target,
    required this.progress,
    required this.onTap,
    this.onDelete,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _line),
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: const Color(0xFFF0F5F0),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.flag_outlined, color: _forest, size: 27),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Rp${_rupiah(amount)} / Rp${_rupiah(target)}',
                    style: const TextStyle(fontSize: 10, color: _muted),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      color: _sage,
                      backgroundColor: const Color(0xFFE9EEEA),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, color: _muted),
              onSelected: (value) async {
                if (value == 'edit' && onEdit != null) {
                  await onEdit!();
                }
                if (value == 'delete' && onDelete != null) {
                  await onDelete!();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit goal')),
                PopupMenuItem(value: 'delete', child: Text('Delete goal')),
              ],
            ),
          ],
        ),
      ),
    ),
  );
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
