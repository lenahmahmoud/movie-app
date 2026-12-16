import 'package:cinelog/core/constants.dart';
import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/features/auth/domain/app_user.dart';
import 'package:cinelog/features/auth/domain/auth_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Firebase-backed implementation of [AuthRepository].
///
/// [FirebaseAuth] and [FirebaseFirestore] are injected through the constructor
/// so the repository can be tested with fakes.
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({required this.auth, required this.firestore});

  final FirebaseAuth auth;
  final FirebaseFirestore firestore;

  @override
  Stream<AppUser?> authStateChanges() {
    return auth.authStateChanges().map((user) {
      if (user == null) {
        return null;
      }
      return AppUser.fromFirebaseUser(user);
    });
  }

  @override
  AppUser? get currentUser {
    final user = auth.currentUser;
    if (user == null) {
      return null;
    }
    return AppUser.fromFirebaseUser(user);
  }

  @override
  Future<void> signIn(String email, String password) async {
    email = email.trim().toLowerCase();
    try {
      await auth.signInWithEmailAndPassword(email: email, password: password);
    } on FirebaseAuthException catch (error) {
      throw mapFirebaseAuthException(error);
    }
  }

  @override
  Future<void> register(
    String displayName,
    String email,
    String password,
  ) async {
    displayName = displayName.trim();
    email = email.trim().toLowerCase();

    User? createdUser;
    try {
      final credential = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      createdUser = credential.user;
      if (createdUser == null) {
        throw const UnknownException('Failed to create account.');
      }

      // Set the display name on the Auth user.
      await createdUser.updateDisplayName(displayName);

      // Create the user profile document in Firestore. A transaction is used so
      // the write fails fast when offline instead of being queued forever.
      await _createUserProfile(createdUser.uid, displayName);
    } on FirebaseAuthException catch (error) {
      // Roll back the freshly created Auth user so no half-created account
      // survives a failed registration.
      await _cleanupCreatedUser(createdUser);
      throw mapFirebaseAuthException(error);
    } on FirebaseException catch (error) {
      // The Firestore write failed: remove the Auth user we just created so
      // there is no orphaned account, then rethrow the mapped error.
      await _cleanupCreatedUser(createdUser);
      throw mapFirebaseException(error);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await auth.signOut();
    } on FirebaseAuthException catch (error) {
      throw mapFirebaseAuthException(error);
    }
  }

  @override
  Future<void> reauthenticate(String password) async {
    final user = auth.currentUser;
    if (user == null) {
      throw const AuthException('No user is signed in.', 'no-signed-in-user');
    }
    try {
      final credential = EmailAuthProvider.credential(
        email: user.email ?? '',
        password: password,
      );
      await user.reauthenticateWithCredential(credential);
    } on FirebaseAuthException catch (error) {
      throw mapFirebaseAuthException(error);
    }
  }

  @override
  Future<void> deleteAccount() async {
    final user = auth.currentUser;
    if (user == null) {
      throw const AuthException('No user is signed in.', 'no-signed-in-user');
    }
    try {
      await user.delete();
    } on FirebaseAuthException catch (error) {
      throw mapFirebaseAuthException(error);
    }
  }

  Future<void> _createUserProfile(String uid, String displayName) async {
    final doc = firestore.collection(Constants.usersCollection).doc(uid);
    await firestore.runTransaction((transaction) async {
      transaction.set(doc, {
        'displayName': displayName,
        'bio': '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Deletes the Auth user created during registration, ignoring cleanup
  /// failures (the original registration error takes precedence).
  Future<void> _cleanupCreatedUser(User? user) async {
    if (user == null) {
      return;
    }
    // Only delete the account that was actually created, never a previously
    // signed-in user whose operation happened to fail.
    if (auth.currentUser?.uid != user.uid) {
      return;
    }
    try {
      await user.delete();
    } on FirebaseAuthException {
      // Ignore: the original registration error takes precedence.
    }
  }
}
