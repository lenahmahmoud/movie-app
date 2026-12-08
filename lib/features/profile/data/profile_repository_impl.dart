import 'package:cinelog/core/constants.dart';
import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/features/profile/domain/profile_repository.dart';
import 'package:cinelog/features/profile/domain/user_profile.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Firestore-backed profile repository.
class ProfileRepositoryImpl implements ProfileRepository {
  /// Creates a [ProfileRepositoryImpl].
  ProfileRepositoryImpl({required this.firestore, required this.auth});

  /// Firestore instance.
  final FirebaseFirestore firestore;

  /// Firebase Auth instance (used to update Auth displayName).
  final FirebaseAuth auth;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      firestore.collection(Constants.usersCollection).doc(uid);

  @override
  Stream<UserProfile?> watch(String uid) {
    return _userDoc(uid)
        .snapshots()
        .map((doc) {
          final data = doc.data();
          if (!doc.exists || data == null) return null;
          return UserProfile.fromMap(doc.id, data);
        })
        .handleError((Object error, StackTrace stackTrace) {
          if (kDebugMode) {
            debugPrint('profile.watch failed (uid=$uid): $error');
          }
          throw mapError(error, stackTrace);
        });
  }

  @override
  Future<void> update(String uid, String displayName, String bio) async {
    final trimmedName = displayName.trim();
    final trimmedBio = bio.trim();
    if (trimmedName.isEmpty ||
        trimmedName.length > Constants.displayNameMaxLength) {
      throw const ValidationException('Display name must be 1-50 characters.');
    }
    if (trimmedBio.length > Constants.bioMaxLength) {
      throw const ValidationException('Bio must be at most 160 characters.');
    }
    final current = auth.currentUser;
    if (current == null || current.uid != uid) {
      throw const AuthException(
        'You can only update your own profile.',
        'permission-denied',
      );
    }
    try {
      // Update Firestore profile doc.
      await _userDoc(uid).set({
        'displayName': trimmedName,
        'bio': trimmedBio,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Update Auth display name for the current user.
      await current.updateDisplayName(trimmedName);

      // Propagate display name to all of this user's reviews in batches of 400.
      await _updateReviewUserNames(uid, trimmedName);
    } on AppException {
      rethrow;
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        debugPrint('profile.update failed (uid=$uid): $e');
      }
      throw mapFirebaseException(e);
    } catch (e) {
      throw mapError(e);
    }
  }

  Future<void> _updateReviewUserNames(String uid, String displayName) async {
    final snap = await firestore
        .collection(Constants.reviewsCollection)
        .where('userId', isEqualTo: uid)
        .get();
    if (snap.docs.isEmpty) return;
    final docs = snap.docs;
    for (var i = 0; i < docs.length; i += 400) {
      final batch = firestore.batch();
      final end = (i + 400 < docs.length) ? i + 400 : docs.length;
      for (var j = i; j < end; j++) {
        batch.update(docs[j].reference, {
          'userName': displayName,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }
  }

  @override
  Future<void> deleteAllUserData(String uid) async {
    try {
      // Delete watchlist subcollection docs.
      await _deleteCollectionDocs(
        firestore
            .collection(Constants.usersCollection)
            .doc(uid)
            .collection(Constants.watchlistSubcollection),
      );

      // Delete user's reviews.
      await _deleteQueryDocs(
        firestore
            .collection(Constants.reviewsCollection)
            .where('userId', isEqualTo: uid),
      );

      // Delete user profile doc.
      await _userDoc(uid).delete();
    } on AppException {
      rethrow;
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        debugPrint('profile.deleteAllUserData failed (uid=$uid): $e');
      }
      throw mapFirebaseException(e);
    } catch (e) {
      throw mapError(e);
    }
  }

  Future<void> _deleteCollectionDocs(
    CollectionReference<Map<String, dynamic>> collection,
  ) async {
    await _deleteQueryDocs(collection);
  }

  Future<void> _deleteQueryDocs(Query<Map<String, dynamic>> query) async {
    // Re-query each iteration; deleted docs disappear so no cursor needed.
    while (true) {
      final snap = await query.orderBy(FieldPath.documentId).limit(400).get();
      if (snap.docs.isEmpty) return;
      final batch = firestore.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      if (snap.docs.length < 400) return;
    }
  }
}
