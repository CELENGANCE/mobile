import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

String _rp(int v) =>
    'Rp${v.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';

const _icons = <String, IconData>{
  'House': Icons.home_rounded,
  'Vehicle': Icons.directions_car_rounded,
  'Emergency': Icons.shield_rounded,
  'Travel': Icons.flight_takeoff_rounded,
  'Investment': Icons.trending_up_rounded,
};

BoxDecoration _card() => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(22),
  boxShadow: const [
    BoxShadow(color: Color(0x120C3C31), blurRadius: 18, offset: Offset(0, 6)),
  ],
);

Widget _bar(double value, Color color) => ClipRRect(
  borderRadius: BorderRadius.circular(10),
  child: LinearProgressIndicator(
    value: value,
    minHeight: 10,
    color: color,
    backgroundColor: const Color(0xFFE8EEE9),
  ),
);

class SavingsAllocationPanel extends StatelessWidget {
  final int netCashflow;
  final double? savingsPercentage;
  final int? allocation;
  final int? remaining;
  final int assigned;
  final String? error;

  const SavingsAllocationPanel({
    super.key,
    required this.netCashflow,
    required this.savingsPercentage,
    required this.allocation,
    required this.remaining,
    required this.assigned,
    required this.error,
  });

  @override
  Widget build(BuildContext context) {
    const muted = TextStyle(fontSize: 12, color: AppColors.textSecondary);
    final total = allocation ?? 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _card(),
      child: error != null
          ? const Text('AI allocation is unavailable. Pull down to retry.', style: muted)
          : allocation == null
          ? const LinearProgressIndicator(color: AppColors.emerald)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  savingsPercentage == null
                      ? 'Left to assign'
                      : 'Left to assign from your ${savingsPercentage!.round()}% savings',
                  style: muted,
                ),
                const SizedBox(height: 4),
                Text(
                  _rp(remaining ?? 0),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 12),
                _bar(total > 0 ? (assigned / total).clamp(0.0, 1.0) : 0, AppColors.emerald),
                const SizedBox(height: 8),
                Text('${_rp(assigned)} of ${_rp(total)} assigned', style: muted),
              ],
            ),
    );
  }
}

class GoalCard extends StatelessWidget {
  final String title;
  final int amount;
  final int target;
  final double progress;
  final VoidCallback onTap;
  final int plannedAmount;
  final int maxAllocation;
  final VoidCallback onSetAllocation;
  final bool showTransfer;
  final bool canTransfer;
  final VoidCallback onTransfer;
  final Future<void> Function()? onDelete;
  final Future<void> Function()? onEdit;

  const GoalCard({
    super.key,
    required this.title,
    required this.amount,
    required this.target,
    required this.progress,
    required this.onTap,
    required this.plannedAmount,
    required this.maxAllocation,
    required this.onSetAllocation,
    required this.showTransfer,
    required this.canTransfer,
    required this.onTransfer,
    this.onDelete,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final split = title.indexOf(': ');
    final category = split > 0 ? title.substring(0, split) : '';
    final name = split > 0 ? title.substring(split + 2) : title;
    const muted = TextStyle(fontSize: 11, color: AppColors.textSecondary);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));

    return Container(
      decoration: _card(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AppColors.mint,
                      child: Icon(_icons[category] ?? Icons.flag_rounded, color: AppColors.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          Text('Target ${_rp(target)}', style: muted),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert_rounded, color: AppColors.textSecondary),
                      onSelected: (v) => v == 'edit' ? onEdit?.call() : onDelete?.call(),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Edit goal')),
                        PopupMenuItem(value: 'delete', child: Text('Delete goal')),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _rp(amount),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    Text('${(progress * 100).round()}%', style: muted),
                  ],
                ),
                const SizedBox(height: 8),
                _bar(progress, AppColors.primary),
                const SizedBox(height: 12),
                Text('This month: ${_rp(plannedAmount)} (max ${_rp(maxAllocation)})', style: muted),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: onSetAllocation,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: shape,
                        ),
                        child: const Text('Set amount'),
                      ),
                    ),
                    if (showTransfer) ...[
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: canTransfer ? onTransfer : null,
                        icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                        label: const Text('Transfer'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          shape: shape,
                        ),
                      ),
                    ],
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

class _ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll('.', '');
    final value = int.tryParse(digits);
    final text = value == null ? '' : _rp(value).substring(2);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Mengembalikan nominal yang dipilih, atau null kalau ditutup.
Future<int?> showAllocationSheet(
  BuildContext context, {
  required String goalName,
  required int current,
  required int max,
}) {
  var text = current == 0 ? '' : _rp(current).substring(2);

  var version = 0;

  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setSheetState) {
        final value = int.tryParse(text.replaceAll('.', '')) ?? 0;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            22,
            0,
            22,
            22 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                goalName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: ValueKey(version),
                initialValue: text,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [_ThousandsFormatter()],
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                decoration: InputDecoration(
                  prefixText: 'Rp ',
                  hintText: '0',
                  helperText: 'Up to ${_rp(max)}',
                  errorText: value > max ? 'Maximum is ${_rp(max)}' : null,
                ),
                onChanged: (v) => setSheetState(() => text = v),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: ActionChip(
                  label: const Text('Use maximum'),
                  onPressed: () => setSheetState(() {
                    text = _rp(max).substring(2);
                    version++;
                  }),
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: value > max ? null : () => Navigator.pop(sheetContext, value),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Apply amount'),
              ),
            ],
          ),
        );
      },
    ),
  );
}
