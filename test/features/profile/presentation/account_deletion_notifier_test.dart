import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/features/auth/domain/app_user.dart';
import 'package:cinelog/features/auth/domain/auth_repository.dart';
import 'package:cinelog/features/auth/presentation/providers/auth_providers.dart';
import 'package:cinelog/features/profile/domain/profile_repository.dart';
import 'package:cinelog/features/profile/presentation/providers/profile_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepo extends Mock implements AuthRepository {}

class _MockProfileRepo extends Mock implements ProfileRepository {}

void main() {
  group('AccountDeletionNotifier', () {
    late _MockAuthRepo authRepo;
    late _MockProfileRepo profileRepo;
    late ProviderContainer container;

    const user = AppUser(uid: 'u1', email: 'a@a.com', displayName: 'Alice');

    setUp(() {
      authRepo = _MockAuthRepo();
      profileRepo = _MockProfileRepo();
      container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          profileRepositoryProvider.overrideWithValue(profileRepo),
          authStateProvider.overrideWith((ref) => Stream.value(user)),
        ],
      );
      container.listen(authStateProvider, (_, _) {});
    });

    tearDown(() => container.dispose());

    test('deletes in correct order after reauth', () async {
      await container.read(authStateProvider.future);
      when(() => authRepo.reauthenticate('pw')).thenAnswer((_) async {});
      when(() => profileRepo.deleteAllUserData('u1')).thenAnswer((_) async {});
      when(() => authRepo.deleteAccount()).thenAnswer((_) async {});

      await container
          .read(accountDeletionProvider.notifier)
          .deleteAccount(password: 'pw');

      verifyInOrder([
        () => authRepo.reauthenticate('pw'),
        () => profileRepo.deleteAllUserData('u1'),
        () => authRepo.deleteAccount(),
      ]);
      final state = container.read(accountDeletionProvider);
      expect(state.hasError, isFalse);
    });

    test('stops on wrong password and does not delete data', () async {
      await container.read(authStateProvider.future);
      when(() => authRepo.reauthenticate('bad')).thenThrow(
        const AuthException(
          'Email or password is incorrect.',
          'wrong-password',
        ),
      );

      await container
          .read(accountDeletionProvider.notifier)
          .deleteAccount(password: 'bad');

      verify(() => authRepo.reauthenticate('bad')).called(1);
      verifyNever(() => profileRepo.deleteAllUserData(any()));
      verifyNever(() => authRepo.deleteAccount());

      final state = container.read(accountDeletionProvider);
      expect(state.hasError, isTrue);
    });
  });
}
