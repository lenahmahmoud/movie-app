import 'package:cinelog/features/auth/domain/app_user.dart';
import 'package:cinelog/features/auth/presentation/providers/auth_providers.dart';
import 'package:cinelog/features/profile/domain/profile_repository.dart';
import 'package:cinelog/features/profile/domain/user_profile.dart';
import 'package:cinelog/features/profile/presentation/providers/profile_providers.dart';
import 'package:cinelog/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockProfileRepo extends Mock implements ProfileRepository {}

void main() {
  testWidgets('EditProfileScreen validates and submits', (tester) async {
    final repo = _MockProfileRepo();
    when(() => repo.watch('u1')).thenAnswer(
      (_) => Stream.value(
        UserProfile(
          uid: 'u1',
          displayName: 'Alice',
          bio: 'Hello',
          createdAt: DateTime(2026, 1, 1),
        ),
      ),
    );
    when(() => repo.update('u1', 'Alice 2', 'Hello')).thenAnswer((_) async {});

    final router = GoRouter(
      initialLocation: '/profile/edit',
      routes: [
        GoRoute(
          path: '/profile',
          builder: (context, state) =>
              const Scaffold(body: Text('Profile Home')),
          routes: [
            GoRoute(
              path: 'edit',
              builder: (context, state) => const EditProfileScreen(),
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileRepositoryProvider.overrideWithValue(repo),
          authStateProvider.overrideWith(
            (ref) => Stream.value(
              const AppUser(uid: 'u1', email: 'a@a.com', displayName: 'Alice'),
            ),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Alice'), findsOneWidget);

    // Invalid: clear name -> Save disabled.
    await tester.enterText(find.byType(TextField).first, '');
    await tester.pump();
    final saveButton = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(saveButton.onPressed, isNull);

    // Valid change enables save.
    await tester.enterText(find.byType(TextField).first, 'Alice 2');
    await tester.pump();
    final saveButton2 = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(saveButton2.onPressed, isNotNull);

    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    verify(() => repo.update('u1', 'Alice 2', 'Hello')).called(1);
  });
}
