import 'package:flutter_test/flutter_test.dart';
import 'package:dynamic_backend_bridge/dynamic_backend_bridge.dart';

class MockNotificationService implements NotificationService {
  final List<Map<String, dynamic>> scheduledNotifications = [];
  final List<int> cancelledNotificationIds = [];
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
    cancelledNotificationIds.add(id);
    scheduledNotifications.removeWhere((item) => item['id'] == id);
  }

  @override
  Future<void> cancelAllNotifications() async {
    scheduledNotifications.clear();
  }
}

void main() {
  group('FCM Data Message Handling', () {
    late MockNotificationService mockNotificationService;

    setUp(() {
      mockNotificationService = MockNotificationService();
    });

    test('SYNC_SCHEDULE action schedules local notification correctly', () async {
      const scheduledIso = '2026-08-10T14:30:00.000Z';
      final message = RemoteMessage(
        data: {
          'action': 'SYNC_SCHEDULE',
          'taskId': 'task_abc',
          'title': 'Test Title',
          'body': 'Test Body',
          'notificationTime': scheduledIso,
        },
      );

      await handleFCMDataMessage(message, mockNotificationService);

      expect(mockNotificationService.scheduledNotifications.length, equals(1));
      final item = mockNotificationService.scheduledNotifications.first;
      expect(item['id'], equals('task_abc'.hashCode));
      expect(item['title'], equals('Test Title'));
      expect(item['body'], equals('Test Body'));
      expect(item['scheduledDateTime'], equals(DateTime.parse(scheduledIso)));
    });

    test('SYNC_SCHEDULE action with integer taskId schedules notification', () async {
      const scheduledIso = '2026-08-10T15:00:00.000Z';
      final message = RemoteMessage(
        data: {
          'action': 'SYNC_SCHEDULE',
          'taskId': '12345',
          'title': 'Task 12345',
          'body': 'Body 12345',
          'notificationTime': scheduledIso,
        },
      );

      await handleFCMDataMessage(message, mockNotificationService);

      expect(mockNotificationService.scheduledNotifications.length, equals(1));
      final item = mockNotificationService.scheduledNotifications.first;
      expect(item['id'], equals(12345));
    });

    test('CANCEL_SCHEDULE action cancels local notification correctly', () async {
      final message = RemoteMessage(
        data: {
          'action': 'CANCEL_SCHEDULE',
          'taskId': 'task_to_cancel',
        },
      );

      final expectedId = 'task_to_cancel'.hashCode;
      await handleFCMDataMessage(message, mockNotificationService);

      expect(
        mockNotificationService.cancelledNotificationIds,
        contains(expectedId),
      );
    });

    test('Unrelated actions are ignored by data sync handler', () async {
      final message = RemoteMessage(
        data: {
          'action': 'OTHER_ACTION',
          'taskId': 'task_1',
        },
      );

      await handleFCMDataMessage(message, mockNotificationService);

      expect(mockNotificationService.scheduledNotifications, isEmpty);
      expect(mockNotificationService.cancelledNotificationIds, isEmpty);
    });
  });
}
