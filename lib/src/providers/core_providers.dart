import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/auth_repository.dart';
import '../database/database_repository.dart';
import '../services/notification_service.dart';
import '../services/remote_notification_service.dart';
import '../services/theme_service.dart';

class BackendState {
  final SupabaseClient client;
  final AuthRepository authRepo;
  final DatabaseRepository dbRepo;
  final NotificationService notifService;
  final RemoteNotificationService? remoteNotifService;

  BackendState({
    required this.client,
    required this.authRepo,
    required this.dbRepo,
    required this.notifService,
    this.remoteNotifService,
  });
}

class BackendStateNotifier extends Notifier<BackendState?> {
  @override
  BackendState? build() => null;

  void setState(BackendState state) {
    this.state = state;
  }
}

final backendStateProvider =
    NotifierProvider<BackendStateNotifier, BackendState?>(
      BackendStateNotifier.new,
    );

BackendState _requireState(Ref ref) {
  final state = ref.watch(backendStateProvider);
  if (state == null) {
    throw StateError(
      'DynamicBackendBridge has not been initialized. Call initialize() first.',
    );
  }
  return state;
}

/// Provider for the Supabase Client
final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => _requireState(ref).client,
);

/// Provider for AuthRepository
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => _requireState(ref).authRepo,
);

/// Provider for DatabaseRepository
final databaseRepositoryProvider = Provider<DatabaseRepository>(
  (ref) => _requireState(ref).dbRepo,
);

/// Provider for NotificationService
final notificationServiceProvider = Provider<NotificationService>(
  (ref) => _requireState(ref).notifService,
);

/// Provider for RemoteNotificationService
final remoteNotificationServiceProvider = Provider<RemoteNotificationService?>(
  (ref) => _requireState(ref).remoteNotifService,
);

/// Provider for the current UserEntity (Authentication state)
final currentUserProvider = StreamProvider((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  return authRepo.authStateChanges;
});

/// Provider for SharedPreferences
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Initialize sharedPreferencesProvider in main()');
});

/// Provider for ThemeService
final themeServiceProvider = Provider<ThemeService>((ref) {
  return ThemeService(prefs: ref.watch(sharedPreferencesProvider));
});

/// Notifier managing current ThemeMode and persisting changes to SharedPreferences
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    return ref.watch(themeServiceProvider).getThemeMode();
  }

  void setThemeMode(ThemeMode mode) {
    if (state == mode) return;
    state = mode;
    ref.read(themeServiceProvider).setThemeMode(mode);
  }
}

/// Provider for current ThemeMode (System, Light, Dark)
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
