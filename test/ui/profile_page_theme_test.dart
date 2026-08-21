import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dynamic_backend_bridge/dynamic_backend_bridge.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  final UserEntity? currentUser = const SimpleUserEntity(
    uid: 'u123',
    email: 'user@example.com',
  );

  @override
  Stream<UserEntity?> get authStateChanges => Stream.value(currentUser);

  @override
  Future<UserEntity?> signIn(String email, String password) async =>
      currentUser;

  @override
  Future<void> signOut() async {}

  @override
  Future<UserEntity?> signUp(String email, String password) async =>
      currentUser;

  @override
  Future<String?> validateConnection() async => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'DynamicProfilePage displays Appearance options and switches themes',
    (WidgetTester tester) async {
      final fakeAuth = _FakeAuthRepository();
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeAuth),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: Scaffold(body: DynamicProfilePage())),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Appearance card exists
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Select a color theme for this device'), findsOneWidget);
      expect(find.text('System'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);

      // Initial state should be System
      expect(container.read(themeModeProvider), equals(ThemeMode.system));

      // Tap Dark mode
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(container.read(themeModeProvider), equals(ThemeMode.dark));

      // Tap Light mode
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(container.read(themeModeProvider), equals(ThemeMode.light));

      // Tap System mode
      await tester.tap(find.text('System'));
      await tester.pumpAndSettle();
      expect(container.read(themeModeProvider), equals(ThemeMode.system));
    },
  );
}
