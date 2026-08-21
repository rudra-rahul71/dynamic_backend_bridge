import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth/supabase_auth_impl.dart';
import 'database/supabase_database_impl.dart';
import 'models/app_config.dart';
import 'services/notification_service.dart';
import 'services/remote_notification_service.dart';
import 'providers/core_providers.dart';

class DynamicBackendBridge {
  /// Initializes Supabase auth and database implementations dynamically, and updates
  /// the Riverpod state.
  ///
  /// Provide either a [container] (for initial app boot) or a [ref] (for runtime UI switching).
  ///
  /// For [BackendType.managed], [defaultSupabaseUrl] and [defaultSupabaseAnonKey] will be used.
  /// For [BackendType.customSupabase], the endpoint and key stored in [config] are used.
  static Future<void> initialize({
    required AppConfig config,
    ProviderContainer? container,
    WidgetRef? ref,
    String? defaultSupabaseUrl,
    String? defaultSupabaseAnonKey,
    String dbSchema = 'public',
    String defaultNotificationChannelId = 'default_channel',
    String defaultNotificationChannelName = 'Default Notifications',
    String defaultNotificationChannelDesc = 'Default app notifications',
    String defaultAndroidIcon = 'app_icon',
    bool enableRemoteNotifications = false,
    String? appId,
    NotificationService? notificationService,
  }) async {
    assert(
      container != null || ref != null,
      'You must provide either a ProviderContainer or WidgetRef',
    );

    final notifService = notificationService ?? LocalNotificationService();
    try {
      await notifService.initialize(
        defaultChannelId: defaultNotificationChannelId,
        defaultChannelName: defaultNotificationChannelName,
        defaultChannelDescription: defaultNotificationChannelDesc,
        defaultAndroidIcon: defaultAndroidIcon,
      );
    } catch (e) {
      debugPrint('LocalNotificationService initialization skipped/failed: $e');
    }

    RemoteNotificationService? remoteNotifService;
    if (enableRemoteNotifications) {
      remoteNotifService = FCMNotificationService();
      try {
        await remoteNotifService.initialize();
      } catch (e) {
        debugPrint(
          'RemoteNotificationService initialization skipped/failed: $e',
        );
      }
    }

    // Dispose existing Supabase instance if previously initialized to allow hot swapping backend endpoints
    try {
      await Supabase.instance.dispose();
    } catch (_) {}

    final isManaged = config.backendType == BackendType.managed;
    final url = (isManaged ? defaultSupabaseUrl : config.supabaseUrl) ?? '';
    final anonKey =
        (isManaged ? defaultSupabaseAnonKey : config.supabaseAnonKey) ?? '';

    await Supabase.initialize(
      url: url,
      anonKey: anonKey,
      postgrestOptions: PostgrestClientOptions(schema: dbSchema),
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
    );

    final client = Supabase.instance.client;

    final authRepo = SupabaseAuthImpl(
      client: client,
      remoteNotificationService: remoteNotifService,
      appId: appId,
    );

    final dbRepo = SupabaseDatabaseImpl(client: client, schema: dbSchema);

    final backendState = BackendState(
      client: client,
      authRepo: authRepo,
      dbRepo: dbRepo,
      notifService: notifService,
      remoteNotifService: remoteNotifService,
    );

    if (container != null) {
      container.read(backendStateProvider.notifier).setState(backendState);
    } else if (ref != null) {
      ref.read(backendStateProvider.notifier).setState(backendState);
    }
  }
}
