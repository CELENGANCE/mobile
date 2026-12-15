import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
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

class NotificationService with WidgetsBindingObserver {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static List<AppNotification> sortNewestFirst(
    Iterable<AppNotification> items,
  ) {
    final sorted = items.toList();
    sorted.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sorted;
  }

  static const _storageKeyPrefix = 'celengance_notifications_';
  static const _anonymousStorageKey = '${_storageKeyPrefix}anonymous';
  static const _androidChannelId = 'celengance_finance_heads_up';
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final ValueNotifier<List<AppNotification>> notifications =
      ValueNotifier<List<AppNotification>>(<AppNotification>[]);
  final ValueNotifier<int> unreadCount = ValueNotifier<int>(0);
  bool _initialized = false;
  bool _pollingEnabled = false;
  bool _isSyncing = false;
  Timer? _pollTimer;
  String? _activeToken;
  String _storageKey = _anonymousStorageKey;
  int _sessionGeneration = 0;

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
        description: 'Notifikasi transaksi, anggaran, target, dan AI finance',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      ),
    );
    await androidNotifications?.requestNotificationsPermission();
    WidgetsBinding.instance.addObserver(this);
    _initialized = true;
    ApiService.addAuthTokenListener(_handleAuthTokenChanged);
    await _activateSession(await ApiService.readToken());
  }

  Future<void> refresh() async {
    await _activateSession(await ApiService.readToken());
    if (_activeToken == null) return;
    _pollingEnabled = true;
    await _syncAnnouncements(showPopup: notifications.value.isNotEmpty);
    _startPolling();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_pollingEnabled) return;
    if (state == AppLifecycleState.resumed) {
      _startPolling();
      unawaited(_syncAnnouncements(showPopup: true));
    } else {
      _pollTimer?.cancel();
      _pollTimer = null;
    }
  }

  Future<void> _handleAuthTokenChanged(String? token) async {
    final wasPolling = _pollingEnabled;
    await _activateSession(token);
    if (_activeToken == null) return;
    if (wasPolling) {
      _pollingEnabled = true;
      await _syncAnnouncements(showPopup: false);
      _startPolling();
    }
  }

  Future<void> _activateSession(String? token) async {
    final trimmedToken = token?.trim();
    final normalizedToken = trimmedToken == null || trimmedToken.isEmpty
        ? null
        : trimmedToken;
    if (_activeToken == normalizedToken) return;

    final previousStorageKey = _storageKey;
    final previousToken = _activeToken;
    final generation = ++_sessionGeneration;
    _activeToken = normalizedToken;

    if (normalizedToken == null) {
      _pollingEnabled = false;
      _pollTimer?.cancel();
      _pollTimer = null;
      _storageKey = _anonymousStorageKey;
      notifications.value = [];
      _refreshUnread();
      if (previousToken != null) {
        await _localNotifications.cancelAll();
      }
      return;
    }

    _storageKey = _storageKeyForToken(normalizedToken);
    if (previousStorageKey == _storageKey) {
      return;
    }

    _pollTimer?.cancel();
    _pollTimer = null;
    notifications.value = [];
    _refreshUnread();
    if (previousToken != null) {
      await _localNotifications.cancelAll();
    }
    await _load(generation: generation);
    if (generation != _sessionGeneration) return;
    if (_pollingEnabled) {
      await _syncAnnouncements(showPopup: false);
      _startPolling();
    }
  }

  void _startPolling() {
    if (!_pollingEnabled || _activeToken == null || _pollTimer != null) return;
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      unawaited(_syncAnnouncements(showPopup: true));
    });
  }

  Future<void> _syncAnnouncements({required bool showPopup}) async {
    if (_activeToken == null || !_pollingEnabled || _isSyncing) return;
    final generation = _sessionGeneration;
    _isSyncing = true;
    try {
      final remote = await ApiService.getNotifications().timeout(
        const Duration(seconds: 8),
      );
      if (generation != _sessionGeneration) return;
      await _mergeRemoteNotifications(
        remote,
        showPopup: showPopup,
        generation: generation,
      );
    } catch (_) {
      // Keep locally stored notifications available when offline.
    } finally {
      _isSyncing = false;
      if (generation != _sessionGeneration &&
          _activeToken != null &&
          _pollingEnabled) {
        unawaited(_syncAnnouncements(showPopup: false));
      }
    }
  }

  Future<void> _mergeRemoteNotifications(
    List<Map<String, dynamic>> remote, {
    required bool showPopup,
    required int generation,
  }) async {
    if (generation != _sessionGeneration) return;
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
    notifications.value = sortNewestFirst([...added, ...notifications.value]);
    await _save();
    _refreshUnread();
    if (showPopup && generation == _sessionGeneration) {
      for (final item in added) {
        if (generation != _sessionGeneration) break;
        await _showLocalNotification(item);
      }
    }
  }

  Future<void> _load({required int generation}) async {
    final storageKey = _storageKey;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (generation != _sessionGeneration) return;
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
      notifications.value = sortNewestFirst(notifications.value);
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
    notifications.value = sortNewestFirst([item, ...notifications.value]);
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
    final storageKey = _storageKey;
    final encoded = jsonEncode(
      notifications.value.map((item) => item.toJson()).toList(),
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, encoded);
  }

  static String? notificationRecipientTarget(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return null;

    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      if (payload is! Map) return null;
      final claims = Map<String, dynamic>.from(payload);
      final id =
          claims['user_id'] ??
          claims['userId'] ??
          claims['id'] ??
          claims['sub'];
      if (id == null || id.toString().trim().isEmpty) return null;
      return 'user:${id.toString().trim()}';
    } catch (_) {
      return null;
    }
  }

  static String _storageKeyForToken(String token) {
    final target = notificationRecipientTarget(token);
    if (target != null) {
      final encodedTarget = base64Url
          .encode(utf8.encode(target))
          .replaceAll('=', '');
      return '$_storageKeyPrefix$encodedTarget';
    }

    var first = 0x811c9dc5;
    var second = 0x9e3779b9;
    for (final codeUnit in token.codeUnits) {
      first = ((first ^ codeUnit) * 0x01000193) & 0xffffffff;
      second = ((second ^ codeUnit) + 0x7ed55d16) & 0xffffffff;
    }
    return '$_storageKeyPrefix${first.toRadixString(16)}'
        '${second.toRadixString(16)}';
  }

  void _refreshUnread() {
    unreadCount.value = notifications.value
        .where((item) => !item.isRead)
        .length;
  }
}
