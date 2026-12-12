import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/notification_service.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  String _filter = 'All';

  static const forest = Color(0xFF0B2B16);
  static const muted = Color(0xFF68756D);

  static const Map<String, String> filters = {
    'All': 'All',
    'Transactions': 'Transaksi',
    'Budget': 'Anggaran',
    'Savings Goals': 'Target Tabungan',
    'AI Consultant': 'AI Consultant',
    'System': 'Sistem',
  };

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 430,
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF8FBF8),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x200C3C31),
                blurRadius: 30,
                offset: Offset(0, 10),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _buildHeader(),
              _buildFilters(),
              const Divider(height: 1, color: Color(0xFFE7EDE8)),
              Expanded(
                child: ValueListenableBuilder<List<AppNotification>>(
                  valueListenable: NotificationService.instance.notifications,
                  builder: (context, notifications, _) {
                    final filtered = notifications.where((item) {
                      final selectedCategory = filters[_filter];

                      return _filter == 'All' ||
                          item.category == selectedCategory;
                    }).toList();

                    if (filtered.isEmpty) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'No notifications in this category.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: muted, fontSize: 13),
                          ),
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(14),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final item = filtered[index];

                        return _NotificationCard(
                          item: item,
                          onTap: () async {
                            await NotificationService.instance.markRead(
                              item.id,
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 12, 12),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Notifications',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: forest,
              ),
            ),
          ),

          TextButton(
            onPressed: () async {
              await NotificationService.instance.markAllRead();
            },
            child: const Text(
              'Mark all as read',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: forest,
              ),
            ),
          ),

          IconButton(
            tooltip: 'Close',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded, color: muted, size: 21),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 7),
        itemBuilder: (context, index) {
          final label = filters.keys.elementAt(index);
          final selected = label == _filter;

          return ChoiceChip(
            label: Text(label),
            selected: selected,
            onSelected: (_) => setState(() => _filter = label),
            selectedColor: forest,
            backgroundColor: Colors.white,
            side: BorderSide.none,
            labelStyle: TextStyle(
              color: selected ? Colors.white : forest,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          );
        },
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final AppNotification item;
  final VoidCallback onTap;

  const _NotificationCard({required this.item, required this.onTap});

  static const forest = Color(0xFF0B2B16);
  static const muted = Color(0xFF68756D);
  static const pink = Color(0xFFF75D80);

  @override
  Widget build(BuildContext context) {
    final time = DateFormat('dd MMM · HH:mm').format(item.createdAt);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: item.isRead ? Colors.white : const Color(0xFFEAF3EC),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCEADF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _iconForCategory(item.category),
                    color: forest,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1A241D),
                              ),
                            ),
                          ),
                          if (!item.isRead)
                            const Padding(
                              padding: EdgeInsets.only(left: 7),
                              child: Text(
                                'NEW',
                                style: TextStyle(
                                  color: pink,
                                  fontSize: 9,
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
                          fontSize: 11,
                          height: 1.45,
                          color: muted,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        '$time · ${_categoryLabel(item.category)}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF8A958E),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!item.isRead)
                  const Padding(
                    padding: EdgeInsets.only(left: 8, top: 5),
                    child: CircleAvatar(radius: 4, backgroundColor: pink),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _categoryLabel(String category) {
    switch (category) {
      case 'Transaksi':
        return 'Transactions';
      case 'Anggaran':
        return 'Budget';
      case 'Target Tabungan':
        return 'Savings Goals';
      case 'AI Consultant':
        return 'AI Consultant';
      default:
        return 'System';
    }
  }

  static IconData _iconForCategory(String category) {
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
