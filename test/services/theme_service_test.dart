import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dynamic_backend_bridge/dynamic_backend_bridge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ThemeService Tests', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    test('defaults to ThemeMode.system when no preference is saved', () {
      final service = ThemeService(prefs: prefs);
      final mode = service.getThemeMode();
      expect(mode, equals(ThemeMode.system));
    });

    test('saves and retrieves ThemeMode.dark', () async {
      final service = ThemeService(prefs: prefs);
      await service.setThemeMode(ThemeMode.dark);
      final mode = service.getThemeMode();
      expect(mode, equals(ThemeMode.dark));
    });

    test('saves and retrieves ThemeMode.light', () async {
      final service = ThemeService(prefs: prefs);
      await service.setThemeMode(ThemeMode.light);
      final mode = service.getThemeMode();
      expect(mode, equals(ThemeMode.light));
    });

    test('saves and retrieves ThemeMode.system', () async {
      final service = ThemeService(prefs: prefs);
      await service.setThemeMode(ThemeMode.light);
      expect(service.getThemeMode(), equals(ThemeMode.light));

      await service.setThemeMode(ThemeMode.system);
      expect(service.getThemeMode(), equals(ThemeMode.system));
    });
  });

  group('ThemeModeNotifier Tests', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    test('updates theme state and persists on setThemeMode', () async {
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final initial = container.read(themeModeProvider);
      expect(initial, equals(ThemeMode.system));

      container.read(themeModeProvider.notifier).setThemeMode(ThemeMode.dark);

      // Allow async save to finish for the service check
      await Future.delayed(Duration.zero);

      expect(container.read(themeModeProvider), equals(ThemeMode.dark));

      // Verify saved in service
      final themeService = container.read(themeServiceProvider);
      expect(themeService.getThemeMode(), equals(ThemeMode.dark));
    });
  });
}
