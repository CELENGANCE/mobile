import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/notification_service.dart';
import '../widgets/celengance_header.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  String _filter = 'Semua';

  static const _filters = [
    'Semua',
    'Transaksi',
    'Anggaran',
    'Target Tabungan',
    'AI Consultant',
    'Sistem',
  ];

  @override
  Widget build(BuildContext context) {
    const forest = Color(0xFF0B2B16);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F6),
      appBar: CelenganceHeader(
        backgroundColor: const Color(0xFFF6F8F6),
        showBell: false,
        action: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Kembali',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back_rounded, color: forest),
            ),
            TextButton(
              onPressed: () => NotificationService.instance.markAllRead(),
              child: const Text(
                'Tandai semua dibaca',
                style: TextStyle(
                  color: forest,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final label = _filters[index];
                final selected = label == _filter;
                return ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  onSelected: (_) => setState(() => _filter = label),
                  selectedColor: forest,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : forest,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  side: BorderSide.none,
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ValueListenableBuilder<List<AppNotification>>(
              valueListenable: NotificationService.instance.notifications,
              builder: (context, notifications, _) {
                final filtered = notifications.where((item) {
                  return _filter == 'Semua' || item.category == _filter;
                }).toList();
                if (filtered.isEmpty) {
                  return const Center(
                    child: Text('Belum ada notifikasi pada kategori ini'),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    return _NotificationCard(
                      item: item,
                      onTap: () async {
                        await NotificationService.instance.markRead(item.id);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(item.action)));
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final AppNotification item;
  final VoidCallback onTap;

  const _NotificationCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final icon = _iconForCategory(item.category);
    final time = DateFormat('dd MMM · HH.mm').format(item.createdAt);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: item.isRead ? Colors.white : const Color(0xFFEAF3EC),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCEADF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: const Color(0xFF0B2B16)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.title,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1A241D),
                              ),
                            ),
                          ),
                          if (!item.isRead)
                            const Padding(
                              padding: EdgeInsets.only(left: 8),
                              child: Text(
                                'Baru',
                                style: TextStyle(
                                  color: Color(0xFFF75D80),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item.body,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.45,
                          color: Color(0xFF667168),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$time · ${item.category}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF8A958E),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _iconForCategory(String category) {
    switch (category) {
      case 'Transaksi':
        return Icons.receipt_long_rounded;
      case 'Anggaran':
        return Icons.pie_chart_outline_rounded;
      case 'Target Tabungan':
        return Icons.savings_outlined;
      case 'AI Consultant':
        return Icons.auto_awesome_rounded;
      default:
        return Icons.settings_outlined;
    }
  }
}
