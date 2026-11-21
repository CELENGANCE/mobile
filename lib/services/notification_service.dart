import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_service.dart';

class AppNotification {
  final String id;
  final String title;
  final String body;
  final String category;
  final String action;
  final DateTime createdAt;
  final bool isRead;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.action,
    required this.createdAt,
    required this.isRead,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'category': category,
    'action': action,
    'createdAt': createdAt.toIso8601String(),
    'isRead': isRead,
  };

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      category: json['category']?.toString() ?? 'Sistem',
      action: json['action']?.toString() ?? 'dashboard',
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      isRead: json['isRead'] == true,
    );
  }

  AppNotification copyWith({bool? isRead}) => AppNotification(
    id: id,
    title: title,
    body: body,
    category: category,
    action: action,
    createdAt: createdAt,
    isRead: isRead ?? this.isRead,
  );
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const _storageKey = 'celengance_notifications';
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final ValueNotifier<List<AppNotification>> notifications =
      ValueNotifier<List<AppNotification>>(<AppNotification>[]);
  final ValueNotifier<int> unreadCount = ValueNotifier<int>(0);
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    await _localNotifications.initialize(
      const InitializationSettings(android: androidSettings, iOS: iosSettings),
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _load();
    await _syncAnnouncements();
  }

  Future<void> _syncAnnouncements() async {
    try {
      final remote = await ApiService.getNotifications();
      final existingIds = notifications.value.map((item) => item.id).toSet();
      final announcements = remote
          .where((item) {
            return item['source'] == 'announcement';
          })
          .map((item) {
            final id = 'announcement-${item['id']}';
            return AppNotification(
              id: id,
              title: item['title']?.toString() ?? 'Pengumuman',
              body: item['body']?.toString() ?? '',
              category: 'Sistem',
              action: 'announcements',
              createdAt:
                  DateTime.tryParse(item['created_at']?.toString() ?? '') ??
                  DateTime.now(),
              isRead: existingIds.contains(id),
            );
          })
          .where((item) => !existingIds.contains(item.id))
          .toList();

      if (announcements.isNotEmpty) {
        notifications.value = [...notifications.value, ...announcements];
        await _save();
        _refreshUnread();
      }
    } catch (_) {
      // Keep locally stored notifications available when offline.
    }
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) {
      final now = DateTime.now();
      notifications.value = [
        AppNotification(
          id: 'goal-achieved',
          title: 'Target tabungan tercapai!',
          body: 'Target Laptop kamu telah mencapai 100%. Kerja bagus!',
          category: 'Target Tabungan',
          action: 'savings_goals',
          createdAt: now.subtract(const Duration(minutes: 30)),
          isRead: false,
        ),
        AppNotification(
          id: 'budget-warning',
          title: 'Anggaran hampir habis',
          body: 'Anggaran Makanan telah digunakan sebesar 85%.',
          category: 'Anggaran',
          action: 'budgets',
          createdAt: now.subtract(const Duration(hours: 1, minutes: 15)),
          isRead: false,
        ),
        AppNotification(
          id: 'ai-analysis',
          title: 'Analisis keuangan tersedia',
          body: 'AI telah menyelesaikan analisis pengeluaran mingguan Anda.',
          category: 'AI Consultant',
          action: 'ai_consultant',
          createdAt: now.subtract(const Duration(days: 1)),
          isRead: true,
        ),
        AppNotification(
          id: 'income-saved',
          title: 'Pemasukan berhasil dicatat',
          body: 'Pemasukan sebesar Rp2.500.000 berhasil ditambahkan ke akun Anda.',
          category: 'Transaksi',
          action: 'transactions',
          createdAt: now.subtract(const Duration(days: 1, hours: 1)),
          isRead: true,
        ),
        AppNotification(
          id: 'welcome',
          title: 'Selamat datang di Celenganku!',
          body: 'Mulai catat keuangan dan raih target tabunganmu.',
          category: 'Sistem',
          action: 'dashboard',
          createdAt: now,
          isRead: false,
        ),
      ];
      await _save();
    } else {
      final decoded = jsonDecode(raw) as List;
      notifications.value = decoded
          .map(
            (item) => AppNotification.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList();
    }
    _refreshUnread();
  }

  Future<void> add({
    required String title,
    required String body,
    required String category,
    String action = 'dashboard',
    bool showPush = true,
  }) async {
    final item = AppNotification(
      id: '${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      body: body,
      category: category,
      action: action,
      createdAt: DateTime.now(),
      isRead: false,
    );
    notifications.value = [item, ...notifications.value];
    await _save();
    _refreshUnread();

    if (showPush) {
      await _localNotifications.show(
        item.id.hashCode,
        item.title,
        item.body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'celenganku_finance',
            'Aktivitas Keuangan',
            channelDescription:
                'Notifikasi transaksi, anggaran, target, dan AI finance',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
    }
  }

  Future<void> markAllRead() async {
    notifications.value = [
      for (final item in notifications.value) item.copyWith(isRead: true),
    ];
    await _save();
    _refreshUnread();
  }

  Future<void> markRead(String id) async {
    notifications.value = [
      for (final item in notifications.value)
        item.id == id ? item.copyWith(isRead: true) : item,
    ];
    await _save();
    _refreshUnread();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(notifications.value.map((item) => item.toJson()).toList()),
    );
  }

  void _refreshUnread() {
    unreadCount.value = notifications.value
        .where((item) => !item.isRead)
        .length;
  }
}
