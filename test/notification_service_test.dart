import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/services/notification_service.dart';

String _tokenWithClaims(Map<String, dynamic> claims) {
  final payload = base64Url.encode(utf8.encode(jsonEncode(claims)));
  return 'header.$payload.signature';
}

void main() {
  group('notification ordering', () {
    test('sorts notifications by createdAt descending', () {
      final ordered = NotificationService.sortNewestFirst([
        AppNotification(
          id: 'old',
          title: 'Old',
          body: '',
          category: 'System',
          action: 'dashboard',
          createdAt: DateTime(2026, 1, 1),
          isRead: false,
        ),
        AppNotification(
          id: 'newest',
          title: 'Newest',
          body: '',
          category: 'System',
          action: 'dashboard',
          createdAt: DateTime(2026, 1, 3),
          isRead: false,
        ),
        AppNotification(
          id: 'middle',
          title: 'Middle',
          body: '',
          category: 'System',
          action: 'dashboard',
          createdAt: DateTime(2026, 1, 2),
          isRead: false,
        ),
      ]);

      expect(ordered.map((item) => item.id), ['newest', 'middle', 'old']);
    });
  });

  group('notificationRecipientTarget', () {
    test('uses the authenticated user claim as the notification target', () {
      expect(
        NotificationService.notificationRecipientTarget(
          _tokenWithClaims({'userId': 42}),
        ),
        'user:42',
      );
    });

    test('returns null when the token has no usable user identity', () {
      expect(
        NotificationService.notificationRecipientTarget(
          _tokenWithClaims({'role': 'user'}),
        ),
        isNull,
      );
      expect(
        NotificationService.notificationRecipientTarget('not-a-jwt'),
        isNull,
      );
    });
  });
}
