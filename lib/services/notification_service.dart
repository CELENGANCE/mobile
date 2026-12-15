import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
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

class NotificationService with WidgetsBindingObserver {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const _storageKey = 'celengance_notifications';
  static const _androidChannelId = 'celengance_finance_heads_up';
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final ValueNotifier<List<AppNotification>> notifications =
      ValueNotifier<List<AppNotification>>(<AppNotification>[]);
  final ValueNotifier<int> unreadCount = ValueNotifier<int>(0);
  bool _initialized = false;
  bool _pollingEnabled = false;
  bool _isSyncing = false;
  bool _connecting = false;
  Timer? _pollTimer;
  Timer? _reconnectTimer;
  http.Client? _streamClient;
  StreamSubscription<String>? _streamSubscription;

  Future<void> initialize() async {
    if (_initialized) return;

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
    final androidNotifications = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidNotifications?.createNotificationChannel(
      const AndroidNotificationChannel(
        _androidChannelId,
        'Aktivitas Keuangan',
        description:
            'Notifikasi transaksi, anggaran, target, dan AI finance',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      ),
    );
    await androidNotifications?.requestNotificationsPermission();
    await _load();
    WidgetsBinding.instance.addObserver(this);
    _initialized = true;
    await _syncAnnouncements(showPopup: false);
  }

  Future<void> refresh() async {
    _pollingEnabled = true;
    await _syncAnnouncements(showPopup: notifications.value.isNotEmpty);
    _startPolling();
    unawaited(_connectStream());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_pollingEnabled) return;
    if (state == AppLifecycleState.resumed) {
      _startPolling();
      unawaited(_syncAnnouncements(showPopup: true));
      unawaited(_connectStream());
    } else {
      _pollTimer?.cancel();
      _pollTimer = null;
      _reconnectTimer?.cancel();
      _reconnectTimer = null;
      _closeStream();
    }
  }

  void _startPolling() {
    if (!_pollingEnabled || _pollTimer != null) return;
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      unawaited(_syncAnnouncements(showPopup: true));
    });
  }

  Future<void> _connectStream() async {
    if (!_pollingEnabled || _connecting || _streamSubscription != null) return;
    _connecting = true;
    final client = http.Client();
    _streamClient = client;

    try {
      final response = await ApiService.openNotificationStream(client);
      if (response.statusCode != 200) {
        throw Exception('Notification stream returned ${response.statusCode}');
      }
      _reconnectTimer?.cancel();
      _reconnectTimer = null;
      _streamSubscription = response.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(
            _handleStreamLine,
            onError: (_) => _scheduleReconnect(),
            onDone: _scheduleReconnect,
            cancelOnError: true,
          );
    } catch (_) {
      client.close();
      if (identical(_streamClient, client)) _streamClient = null;
      _scheduleReconnect();
    } finally {
      _connecting = false;
    }
  }

  void _handleStreamLine(String line) {
    if (!line.startsWith('data:')) return;
    final payload = line.substring(5).trim();
    if (payload.isEmpty) return;

    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map) {
        unawaited(
          _mergeRemoteNotifications([
            Map<String, dynamic>.from(decoded),
          ], showPopup: true),
        );
      }
    } catch (_) {
      // Ignore malformed stream events and keep the connection alive.
    }
  }

  void _scheduleReconnect() {
    _streamSubscription = null;
    _streamClient?.close();
    _streamClient = null;
    if (!_pollingEnabled ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 3), () {
      unawaited(_connectStream());
    });
  }

  void _closeStream() {
    final subscription = _streamSubscription;
    _streamSubscription = null;
    if (subscription != null) unawaited(subscription.cancel());
    _streamClient?.close();
    _streamClient = null;
  }

  Future<void> _syncAnnouncements({required bool showPopup}) async {
    if (_isSyncing) return;
    _isSyncing = true;
    try {
      final remote = await ApiService.getNotifications().timeout(
        const Duration(seconds: 8),
      );
      await _mergeRemoteNotifications(remote, showPopup: showPopup);
    } catch (_) {
      // Keep locally stored notifications available when offline.
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _mergeRemoteNotifications(
    List<Map<String, dynamic>> remote, {
    required bool showPopup,
  }) async {
    final knownIds = notifications.value.map((item) => item.id).toSet();
    final added = <AppNotification>[];

    for (final data in remote) {
      final source = data['source']?.toString() ?? 'system';
      final remoteId = data['id']?.toString();
      if (remoteId == null || remoteId.isEmpty) continue;

      final item = AppNotification(
        id: '$source-$remoteId',
        title: data['title']?.toString() ?? 'Pengumuman',
        body: data['body']?.toString() ?? '',
        category: data['category']?.toString() ?? 'Sistem',
        action: data['action']?.toString() ?? 'dashboard',
        createdAt:
            DateTime.tryParse(data['created_at']?.toString() ?? '') ??
            DateTime.now(),
        isRead: false,
      );
      if (knownIds.add(item.id)) added.add(item);
    }

    if (added.isEmpty) return;
    notifications.value = [...added.reversed, ...notifications.value];
    await _save();
    _refreshUnread();
    if (showPopup) {
      for (final item in added) {
        await _showLocalNotification(item);
      }
    }
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) {
      notifications.value = [];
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

    if (showPush) await _showLocalNotification(item);
  }

  Future<void> _showLocalNotification(AppNotification item) =>
      _localNotifications.show(
        item.id.hashCode,
        item.title,
        item.body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _androidChannelId,
            'Aktivitas Keuangan',
            channelDescription:
                'Notifikasi transaksi, anggaran, target, dan AI finance',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
            ticker: 'Notifikasi Celengance',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
      );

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
