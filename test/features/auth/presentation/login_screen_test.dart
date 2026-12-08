import 'dart:async';

import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/features/auth/presentation/providers/auth_providers.dart';
import 'package:cinelog/features/auth/domain/auth_repository.dart';
import 'package:cinelog/features/auth/presentation/login_screen.dart';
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

  testWidgets('shows validation messages when the form is empty', (
    WidgetTester tester,
  ) async {
    when(() => repository.signIn(any(), any())).thenAnswer((_) async {});

    await tester.pumpWidget(wrap(const LoginScreen()));
    await tester.tap(find.text('Sign in'));
    await tester.pump();

    expect(find.text('Email is required.'), findsOneWidget);
    expect(find.text('Password is required.'), findsOneWidget);
  });

  testWidgets('toggles password visibility', (WidgetTester tester) async {
    await tester.pumpWidget(wrap(const LoginScreen()));

    expect(find.byTooltip('Show password'), findsOneWidget);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();

    expect(find.byTooltip('Hide password'), findsOneWidget);
  });

  testWidgets('shows the error message as a snackbar on failure', (
    WidgetTester tester,
  ) async {
    when(() => repository.signIn(any(), any())).thenThrow(
      const AuthException('Email or password is incorrect.', 'wrong-password'),
    );

    await tester.pumpWidget(wrap(const LoginScreen()));
    await tester.enterText(find.byType(TextFormField).at(0), 'ada@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'password1');
    await tester.tap(find.text('Sign in'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));

    expect(find.text('Email or password is incorrect.'), findsOneWidget);
  });

  testWidgets('shows a spinner while signing in', (WidgetTester tester) async {
    final completer = Completer<void>();
    when(() => repository.signIn(any(), any()))
        .thenAnswer((_) => completer.future);

    await tester.pumpWidget(wrap(const LoginScreen()));
    await tester.enterText(find.byType(TextFormField).at(0), 'ada@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'password1');
    await tester.tap(find.text('Sign in'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('submits the sign in when the keyboard done action fires', (
    WidgetTester tester,
  ) async {
    when(() => repository.signIn('ada@example.com', 'password1'))
        .thenAnswer((_) async {});

    await tester.pumpWidget(wrap(const LoginScreen()));
    await tester.enterText(find.byType(TextFormField).at(0), 'ada@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'password1');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    verify(() => repository.signIn('ada@example.com', 'password1')).called(1);
  });
}
