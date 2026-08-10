import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'app_banner_service.dart';
import 'notification_service.dart';

abstract class RemoteNotificationService {
  Future<void> initialize();
  Future<String?> getToken();
  Future<void> deleteToken();
  Stream<String> get onTokenRefresh;
}

/// Top-level background message handler for FCM.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await handleFCMDataMessage(message);
}

/// Processes silent FCM notification sync data payloads (SYNC_SCHEDULE, CANCEL_SCHEDULE).
Future<void> handleFCMDataMessage(
  RemoteMessage message, [
  NotificationService? notificationService,
]) async {
  final service = notificationService ?? LocalNotificationService();
  final action = message.data['action'];

  if (action == 'SYNC_SCHEDULE') {
    final rawTaskId =
        message.data['task_id'] ??
        message.data['taskId'] ??
        message.data['id'];
    if (rawTaskId == null) return;

    final int id = rawTaskId is int
        ? rawTaskId
        : (int.tryParse(rawTaskId.toString()) ??
            (rawTaskId.toString().hashCode.abs() % 2147483647));

    final title = message.data['title']?.toString() ??
        message.notification?.title ??
        'Notification';
    final body = message.data['body']?.toString() ?? message.notification?.body;

    final rawTime = message.data['notification_time'] ??
        message.data['notificationTime'] ??
        message.data['scheduledTime'] ??
        message.data['scheduledDateTime'];

    if (rawTime != null) {
      final scheduledDateTime = DateTime.tryParse(rawTime.toString());
      if (scheduledDateTime != null) {
        await service.scheduleNotificationAtDateTime(
          id: id,
          title: title,
          body: body,
          scheduledDateTime: scheduledDateTime,
        );
      }
    }
  } else if (action == 'CANCEL_SCHEDULE') {
    final rawTaskId =
        message.data['task_id'] ??
        message.data['taskId'] ??
        message.data['id'];
    if (rawTaskId == null) return;

    final int id = rawTaskId is int
        ? rawTaskId
        : (int.tryParse(rawTaskId.toString()) ??
            (rawTaskId.toString().hashCode.abs() % 2147483647));

    await service.cancelNotification(id);
  }
}

class FCMNotificationService implements RemoteNotificationService {
  final FirebaseMessaging _firebaseMessaging;
  final NotificationService _notificationService;
  bool _isInitialized = false;

  FCMNotificationService({
    FirebaseMessaging? firebaseMessaging,
    NotificationService? notificationService,
  })  : _firebaseMessaging = firebaseMessaging ?? FirebaseMessaging.instance,
        _notificationService =
            notificationService ?? LocalNotificationService();

  @override
  Future<void> initialize() async {
    if (_isInitialized || kIsWeb) return;

    try {
      // Request permissions (Required for iOS, and Android 13+)
      await _firebaseMessaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      // Register background message handler
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      // Trigger top in-app banner directly on foreground push notifications and process silent payloads
      FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        debugPrint('Got a message whilst in the foreground!');
        debugPrint('Message data: ${message.data}');

        await handleFCMDataMessage(message, _notificationService);

        final action = message.data['action'];
        if (action != 'SYNC_SCHEDULE' && action != 'CANCEL_SCHEDULE') {
          final title =
              message.notification?.title ??
              message.data['title'] ??
              'Notification';
          final body = message.notification?.body ?? message.data['body'];

          AppBannerService.showInfo(
            null,
            title: title,
            body: body,
            data: message.data,
          );
        }
      });

      _isInitialized = true;
    } catch (e) {
      debugPrint('FCMNotificationService initialization failed: $e');
    }
  }

  @override
  Future<String?> getToken() async {
    if (kIsWeb) return null;
    try {
      if (Platform.isIOS) {
        // Wait up to 3 seconds for APNS token to be available (often delayed on simulators)
        String? apnsToken;
        for (int i = 0; i < 3; i++) {
          apnsToken = await _firebaseMessaging.getAPNSToken();
          if (apnsToken != null) break;
          await Future.delayed(const Duration(seconds: 1));
        }

        if (apnsToken == null) {
          debugPrint(
            'APNS token is not set yet (likely on Simulator). Skipping FCM token fetch.',
          );
          return null;
        }
      }
      return await _firebaseMessaging.getToken();
    } catch (e) {
      debugPrint('FCMNotificationService getToken error: $e');
      return null;
    }
  }

  @override
  Future<void> deleteToken() async {
    if (kIsWeb) return;
    try {
      await _firebaseMessaging.deleteToken();
    } catch (e) {
      debugPrint('FCMNotificationService deleteToken error: $e');
    }
  }

  @override
  Stream<String> get onTokenRefresh => _firebaseMessaging.onTokenRefresh;
}
