// Handles user profile reads/updates and account data deletion.

import 'package:cinelog/constants.dart';
import 'package:cinelog/errors.dart';
import 'package:cinelog/models/user_profile.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection(Constants.usersCollection).doc(uid);

  // Watches the user's profile document.
  Stream<UserProfile?> watchProfile(String uid) {
    return _userDoc(uid).snapshots().map((doc) {
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return UserProfile.fromMap(doc.id, data);
    });
  }

  // Updates profile and also updates the user's name on all their reviews.
  Future<void> updateProfile(String uid, String displayName, String bio) async {
    final trimmedName = displayName.trim();
    final trimmedBio = bio.trim();
    if (trimmedName.isEmpty ||
        trimmedName.length > Constants.displayNameMaxLength) {
      throw const AppError('Display name must be 1-50 characters.');
    }
    if (trimmedBio.length > Constants.bioMaxLength) {
      throw const AppError('Bio must be at most 160 characters.');
    }
    final current = _auth.currentUser;
    if (current == null || current.uid != uid) {
      throw const AppError(
        'You can only update your own profile.',
        code: 'permission-denied',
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

      // Update userName on all of this user's reviews in batches of 400.
      await _updateReviewUserNames(uid, trimmedName);
    } on AppError {
      rethrow;
    } on FirebaseException catch (e) {
      throw AppError(friendlyErrorMessage(e), code: e.code);
    }
  }

  Future<void> _updateReviewUserNames(String uid, String displayName) async {
    final snap = await _firestore
        .collection(Constants.reviewsCollection)
        .where('userId', isEqualTo: uid)
        .get();
    if (snap.docs.isEmpty) return;
    final docs = snap.docs;
    for (var i = 0; i < docs.length; i += 400) {
      final batch = _firestore.batch();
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

  // Deletes watchlist, reviews, and profile doc for the user.
  Future<void> deleteAllUserData(String uid) async {
    try {
      await _deleteQueryDocs(
        _firestore
            .collection(Constants.usersCollection)
            .doc(uid)
            .collection(Constants.watchlistSubcollection),
      );

      await _deleteQueryDocs(
        _firestore
            .collection(Constants.reviewsCollection)
            .where('userId', isEqualTo: uid),
      );

      await _userDoc(uid).delete();
    } on AppError {
      rethrow;
    } on FirebaseException catch (e) {
      throw AppError(friendlyErrorMessage(e), code: e.code);
    }
  }

  Future<void> _deleteQueryDocs(Query<Map<String, dynamic>> query) async {
    while (true) {
      final snap = await query.orderBy(FieldPath.documentId).limit(400).get();
      if (snap.docs.isEmpty) return;
      final batch = _firestore.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      if (snap.docs.length < 400) return;
    }
  }
}
