import 'package:cinelog/app.dart';
import 'package:cinelog/features/auth/domain/app_user.dart';
import 'package:cinelog/features/auth/domain/auth_repository.dart';
import 'package:cinelog/features/auth/presentation/providers/auth_providers.dart';
import 'package:cinelog/features/profile/domain/profile_repository.dart';
import 'package:cinelog/features/profile/presentation/providers/profile_providers.dart';
import 'package:cinelog/features/settings/data/settings_repository_impl.dart';
import 'package:cinelog/features/settings/presentation/screens/settings_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthRepo extends Mock implements AuthRepository {}

class _MockProfileRepo extends Mock implements ProfileRepository {}

void main() {
  testWidgets('Settings screen changes theme mode', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final settingsRepo = SettingsRepositoryImpl(prefs);
    final authRepo = _MockAuthRepo();
    final profileRepo = _MockProfileRepo();
    when(() => authRepo.authStateChanges())
        .thenAnswer((_) => const Stream.empty());
    when(
      () => authRepo.currentUser,
    ).thenReturn(const AppUser(uid: 'u1', email: 'a@a.com', displayName: 'A'));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(settingsRepo),
          initialThemeModeProvider.overrideWithValue(ThemeMode.system),
          authRepositoryProvider.overrideWithValue(authRepo),
          profileRepositoryProvider.overrideWithValue(profileRepo),
        ],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(settingsRepo.loadThemeMode(), ThemeMode.dark);
  });

  testWidgets('Settings screen shows sign out confirmation dialog', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final settingsRepo = SettingsRepositoryImpl(prefs);
    final authRepo = _MockAuthRepo();
    final profileRepo = _MockProfileRepo();
    when(() => authRepo.authStateChanges())
        .thenAnswer((_) => const Stream.empty());
    when(
      () => authRepo.currentUser,
    ).thenReturn(const AppUser(uid: 'u1', email: 'a@a.com', displayName: 'A'));
    when(() => authRepo.signOut()).thenAnswer((_) async {});

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(settingsRepo),
          initialThemeModeProvider.overrideWithValue(ThemeMode.system),
          authRepositoryProvider.overrideWithValue(authRepo),
          profileRepositoryProvider.overrideWithValue(profileRepo),
        ],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(find.text('Sign out?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await tester.pumpAndSettle();

    verify(() => authRepo.signOut()).called(1);
  });
}
