import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:dynamic_backend_bridge/dynamic_backend_bridge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  test('DynamicBackendBridge re-initialization test', () async {
    final container = ProviderContainer();
    final config1 = AppConfig(backendType: BackendType.managed);
    await DynamicBackendBridge.initialize(
      config: config1,
      container: container,
      defaultSupabaseUrl: 'https://managed.supabase.co',
      defaultSupabaseAnonKey:
          'managedKey1234567890123456789012345678901234567890',
    );

    final url1 = Supabase.instance.client.rest.url;
    expect(url1, contains('managed.supabase.co'));

    final config2 = AppConfig(
      backendType: BackendType.customSupabase,
      supabaseUrl: 'https://custom.supabase.co',
      supabaseAnonKey: 'customKey1234567890123456789012345678901234567890',
    );

    await DynamicBackendBridge.initialize(
      config: config2,
      container: container,
      defaultSupabaseUrl: 'https://managed.supabase.co',
      defaultSupabaseAnonKey:
          'managedKey1234567890123456789012345678901234567890',
    );

    final url2 = Supabase.instance.client.rest.url;
    expect(url2, contains('custom.supabase.co'));
  });
}
