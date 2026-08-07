import 'package:flutter_test/flutter_test.dart';
import 'package:dynamic_backend_bridge/dynamic_backend_bridge.dart';

class MockNotificationService implements NotificationService {
  final List<Map<String, dynamic>> scheduledNotifications = [];
  bool isInitialized = false;

  @override
  Future<void> initialize({
    String defaultChannelId = 'default_channel',
    String defaultChannelName = 'Default Notifications',
    String defaultChannelDescription = 'Default app notifications',
    String defaultAndroidIcon = 'app_icon',
  }) async {
    isInitialized = true;
  }

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required Duration duration,
    String? channelId,
    String? channelName,
    String? channelDescription,
  }) async {
    scheduledNotifications.add({
      'id': id,
      'title': title,
      'body': body,
      'duration': duration,
    });
  }

  @override
  Future<void> scheduleNotificationAtDateTime({
    required int id,
    required String title,
    String? body,
    required DateTime scheduledDateTime,
    Map<String, dynamic>? payload,
    String? channelId,
    String? channelName,
    String? channelDescription,
  }) async {
    scheduledNotifications.add({
      'id': id,
      'title': title,
      'body': body,
      'scheduledDateTime': scheduledDateTime,
      'payload': payload,
    });
  }

  @override
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? channelId,
    String? channelName,
    String? channelDescription,
  }) async {}

  @override
  Future<void> cancelNotification(int id) async {
    scheduledNotifications.removeWhere((item) => item['id'] == id);
  }

  @override
  Future<void> cancelAllNotifications() async {
    scheduledNotifications.clear();
  }
}

void main() {
  group('NotificationService', () {
    test('scheduleNotificationAtDateTime stores correct values', () async {
      final service = MockNotificationService();
      await service.initialize();

      final targetTime = DateTime.now().add(const Duration(hours: 2));
      final payload = {'type': 'reminder', 'targetId': '123'};

      await service.scheduleNotificationAtDateTime(
        id: 42,
        title: 'Reminder Title',
        body: 'Reminder Body',
        scheduledDateTime: targetTime,
        payload: payload,
      );

      expect(service.scheduledNotifications.length, equals(1));
      final notification = service.scheduledNotifications.first;
      expect(notification['id'], equals(42));
      expect(notification['title'], equals('Reminder Title'));
      expect(notification['body'], equals('Reminder Body'));
      expect(notification['scheduledDateTime'], equals(targetTime));
      expect(notification['payload'], equals(payload));
    });
  });
}
