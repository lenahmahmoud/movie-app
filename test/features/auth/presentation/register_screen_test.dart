import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/features/auth/presentation/providers/auth_providers.dart';
import 'package:cinelog/features/auth/domain/auth_repository.dart';
import 'package:cinelog/features/auth/presentation/register_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository repository;

  setUp(() {
    repository = MockAuthRepository();
  });

  Widget wrap(Widget child) {
    return ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(home: child),
    );
  }

  Future<void> fillValidForm(WidgetTester tester) async {
    await tester.enterText(find.byType(TextFormField).at(0), 'Ada Lovelace');
    await tester.enterText(find.byType(TextFormField).at(1), 'ada@example.com');
    await tester.enterText(find.byType(TextFormField).at(2), 'password1');
    await tester.enterText(find.byType(TextFormField).at(3), 'password1');
  }

  testWidgets('shows validation error for a short display name', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(wrap(const RegisterScreen()));

    await tester.enterText(find.byType(TextFormField).at(0), 'A');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.pump();

    expect(find.text('Display name must be 2-40 characters.'), findsOneWidget);
  });

  testWidgets('shows validation error for a weak password', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(wrap(const RegisterScreen()));

    await tester.enterText(find.byType(TextFormField).at(0), 'Ada Lovelace');
    await tester.enterText(find.byType(TextFormField).at(1), 'ada@example.com');
    await tester.enterText(find.byType(TextFormField).at(2), 'password');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.pump();

    expect(
      find.text('Password must contain at least one digit.'),
      findsOneWidget,
    );
  });

  testWidgets('shows validation error when passwords do not match', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(wrap(const RegisterScreen()));

    await tester.enterText(find.byType(TextFormField).at(0), 'Ada Lovelace');
    await tester.enterText(find.byType(TextFormField).at(1), 'ada@example.com');
    await tester.enterText(find.byType(TextFormField).at(2), 'password1');
    await tester.enterText(find.byType(TextFormField).at(3), 'password2');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.pump();

    expect(find.text('Passwords do not match.'), findsOneWidget);
  });

  testWidgets('shows the error message as a snackbar on failure', (
    WidgetTester tester,
  ) async {
    when(() => repository.register(any(), any(), any())).thenThrow(
      const AuthException(
        'An account already exists for this email.',
        'email-already-in-use',
      ),
    );

    await tester.pumpWidget(wrap(const RegisterScreen()));
    await fillValidForm(tester);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));

    expect(
      find.text('An account already exists for this email.'),
      findsOneWidget,
    );
  });
}
