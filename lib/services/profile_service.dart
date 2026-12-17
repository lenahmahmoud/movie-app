// Handles user profile reads and account data deletion.

import 'package:cinelog/constants.dart';
import 'package:cinelog/errors.dart';
import 'package:cinelog/models/user_profile.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProfileService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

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
