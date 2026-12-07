import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/features/auth/presentation/providers/auth_providers.dart';
import 'package:cinelog/features/auth/domain/auth_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Notifier for authentication actions: sign in, register and sign out.
///
/// Holds an [AsyncValue] so the UI can react to loading/success/error. Ignores
/// repeat taps while an action is in progress. Surfaces errors as
/// [AppException] messages through [state]; the UI shows them via [ref.listen].
class AuthController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData<void>(null);

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  /// Signs in with [email] and [password]. Ignored while loading.
  Future<void> signIn(String email, String password) async {
    if (state.isLoading) {
      return;
    }
    state = const AsyncLoading<void>();
    state = await AsyncValue.guard(() => _repository.signIn(email, password));
  }

  /// Registers [displayName], [email] and [password]. Ignored while loading.
  Future<void> register(
    String displayName,
    String email,
    String password,
  ) async {
    if (state.isLoading) {
      return;
    }
    state = const AsyncLoading<void>();
    state = await AsyncValue.guard(
      () => _repository.register(displayName, email, password),
    );
  }

  /// Signs the current user out. Ignored while loading.
  Future<void> signOut() async {
    if (state.isLoading) {
      return;
    }
    state = const AsyncLoading<void>();
    state = await AsyncValue.guard(() => _repository.signOut());
  }
}

/// Provides the [AuthController].
final authControllerProvider =
    NotifierProvider<AuthController, AsyncValue<void>>(AuthController.new);

/// Extension to read the last error as a user-facing message.
extension AuthControllerError on AsyncValue<void> {
  /// The error message to show the user, or `null` if there is no error.
  String? get errorMessage {
    if (hasError && error is AppException) {
      return (error as AppException).message;
    }
    return null;
  }
}
