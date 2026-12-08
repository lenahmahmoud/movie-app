import 'package:cinelog/core/widgets/error_view.dart';
import 'package:cinelog/core/widgets/loading_view.dart';
import 'package:cinelog/features/auth/presentation/providers/auth_providers.dart';
import 'package:cinelog/features/auth/domain/app_user.dart';
import 'package:cinelog/features/auth/domain/auth_repository.dart';
import 'package:cinelog/features/auth/presentation/splash_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _NeverEmittingAuthRepository implements AuthRepository {
  @override
  Stream<AppUser?> authStateChanges() => const Stream.empty();

  @override
  AppUser? get currentUser => null;

  @override
  Future<void> signIn(String email, String password) async {}

  @override
  Future<void> register(
    String displayName,
    String email,
    String password,
  ) async {}

  @override
  Future<void> signOut() async {}

  @override
  Future<void> reauthenticate(String password) async {}

  @override
  Future<void> deleteAccount() async {}
}

void main() {
  testWidgets('shows the loading indicator while the auth state loads', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(const SplashScreen()));

    expect(find.byType(LoadingView), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('shows an error with retry after 8 seconds of loading', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(const SplashScreen()));

    await tester.pump(const Duration(seconds: 8));

    expect(
      find.text('Sign-in is taking longer than expected.'),
      findsOneWidget,
    );
    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('retry restarts the loading state', (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(const SplashScreen()));

    await tester.pump(const Duration(seconds: 8));
    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
  });
}

Widget _wrap(Widget child) {
  return ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(_NeverEmittingAuthRepository()),
    ],
    child: MaterialApp(home: child),
  );
}
