import 'package:cinelog/features/auth/domain/app_user.dart';

/// Abstract contract for authentication.
///
/// One implementation exists: [AuthRepositoryImpl].
abstract class AuthRepository {
  /// Emits the current signed-in user, or `null` when signed out.
  Stream<AppUser?> authStateChanges();

  /// The currently signed-in user, or `null` if none.
  AppUser? get currentUser;

  /// Signs in with email and password.
  Future<void> signIn(String email, String password);

  /// Registers a new account with display name, email and password.
  Future<void> register(String displayName, String email, String password);

  /// Signs the current user out.
  Future<void> signOut();

  /// Re-authenticates the current user with their password (Phase 7).
  Future<void> reauthenticate(String password);

  /// Deletes the current user's Auth account (Auth part only, Phase 7).
  Future<void> deleteAccount();
}
