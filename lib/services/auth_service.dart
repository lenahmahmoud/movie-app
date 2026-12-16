// Handles sign in, register, sign out, and account deletion with Firebase Auth.
// Also creates the Firestore user profile document during registration.

import 'package:cinelog/constants.dart';
import 'package:cinelog/errors.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Stream of the currently signed-in Firebase user (or null).
  Stream<User?> authChanges() => _auth.authStateChanges();

  /// The currently signed-in Firebase user, or null.
  User? get currentUser => _auth.currentUser;

  /// Signs in with email and password.
  Future<void> signIn(String email, String password) async {
    final cleanEmail = email.trim().toLowerCase();
    try {
      await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AppError(friendlyErrorMessage(e), code: e.code);
    }
  }

  /// Registers a new account and creates the Firestore profile document.
  /// If the Firestore write fails, the new Auth user is deleted (rolled back).
  Future<void> register(
    String displayName,
    String email,
    String password,
  ) async {
    final cleanName = displayName.trim();
    final cleanEmail = email.trim().toLowerCase();

    User? createdUser;
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      createdUser = credential.user;
      if (createdUser == null) {
        throw const AppError('Failed to create account.');
      }

      // Save the name on the Auth user too.
      await createdUser.updateDisplayName(cleanName);

      // Create the Firestore profile. Transaction makes it fail fast when offline
      // instead of waiting forever for a queued write.
      await _createUserProfile(createdUser.uid, cleanName);
    } on FirebaseAuthException catch (e) {
      await _cleanupCreatedUser(createdUser);
      throw AppError(friendlyErrorMessage(e), code: e.code);
    } on FirebaseException catch (e) {
      await _cleanupCreatedUser(createdUser);
      throw AppError(friendlyErrorMessage(e), code: e.code);
    } catch (e) {
      await _cleanupCreatedUser(createdUser);
      rethrow;
    }
  }

  /// Signs the current user out.
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on FirebaseAuthException catch (e) {
      throw AppError(friendlyErrorMessage(e), code: e.code);
    }
  }

  /// Re-authenticates the current user with their password.
  Future<void> reauthenticate(String password) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AppError('No user is signed in.', code: 'no-signed-in-user');
    }
    try {
      final credential = EmailAuthProvider.credential(
        email: user.email ?? '',
        password: password,
      );
      await user.reauthenticateWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      throw AppError(friendlyErrorMessage(e), code: e.code);
    }
  }

  /// Deletes the current user's Auth account.
  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AppError('No user is signed in.', code: 'no-signed-in-user');
    }
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      throw AppError(friendlyErrorMessage(e), code: e.code);
    }
  }

  // Creates the users/{uid} document with the initial profile fields.
  Future<void> _createUserProfile(String uid, String displayName) async {
    final doc = _firestore.collection(Constants.usersCollection).doc(uid);
    await _firestore.runTransaction((transaction) async {
      transaction.set(doc, {
        'displayName': displayName,
        'bio': '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // Deletes a freshly created Auth user if registration failed after Auth creation.
  // Only deletes if it is the same user to avoid deleting an existing session.
  Future<void> _cleanupCreatedUser(User? user) async {
    if (user == null) return;
    if (_auth.currentUser?.uid != user.uid) return;
    try {
      await user.delete();
    } on FirebaseAuthException {
      // Ignore cleanup errors; the original registration error is more important.
    }
  }
}
