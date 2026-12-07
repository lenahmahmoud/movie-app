import 'dart:async';

import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/features/auth/presentation/providers/auth_providers.dart';
import 'package:cinelog/features/auth/domain/auth_repository.dart';
import 'package:cinelog/features/auth/presentation/controllers/auth_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = MockAuthRepository();
    container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
  });

  group('AuthController', () {
    test('signIn success stores AsyncData without error', () async {
      when(() => repository.signIn('ada@example.com', 'password1'))
          .thenAnswer((_) async {});

      final controller = container.read(authControllerProvider.notifier);
      await controller.signIn('ada@example.com', 'password1');

      final state = container.read(authControllerProvider);
      expect(state.hasValue, isTrue);
      expect(state.errorMessage, isNull);
    });

    test(
      'signIn failure stores AsyncError with the AppException message',
      () async {
        when(() => repository.signIn('ada@example.com', 'password1')).thenThrow(
          const AuthException(
            'Email or password is incorrect.',
            'wrong-password',
          ),
        );

        final controller = container.read(authControllerProvider.notifier);
        await controller.signIn('ada@example.com', 'password1');

        final state = container.read(authControllerProvider);
        expect(state.hasError, isTrue);
        expect(state.errorMessage, 'Email or password is incorrect.');
      },
    );

    test('signOut success stores AsyncData', () async {
      when(() => repository.signOut()).thenAnswer((_) async {});

      final controller = container.read(authControllerProvider.notifier);
      await controller.signOut();

      final state = container.read(authControllerProvider);
      expect(state.hasValue, isTrue);
      expect(state.errorMessage, isNull);
    });

    test('ignores repeat taps while a sign in is in progress', () async {
      final completer = Completer<void>();
      var signInCallCount = 0;
      when(() => repository.signIn('ada@example.com', 'password1'))
          .thenAnswer((_) async {
            signInCallCount++;
            return completer.future;
          });

      final controller = container.read(authControllerProvider.notifier);
      final firstCall = controller.signIn('ada@example.com', 'password1');
      final secondCall = controller.signIn('ada@example.com', 'password1');
      await Future<void>.delayed(Duration.zero);

      expect(signInCallCount, 1);

      completer.complete();
      await Future.wait([firstCall, secondCall]);
    });
  });
}
