// Handles movie reviews in Firestore.
// Review document id is "<movieId>_<uid>" so one user has one review per movie.

import 'package:cinelog/constants.dart';
import 'package:cinelog/errors.dart';
import 'package:cinelog/models/movie.dart';
import 'package:cinelog/models/review.dart';
import 'package:cinelog/validators.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class ReviewService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection(Constants.reviewsCollection);

  DocumentReference<Map<String, dynamic>> _doc(String uid, int movieId) =>
      _collection.doc('${movieId}_$uid');

  // Watches reviews for a movie (newest first).
  Stream<List<Review>> watchForMovie(int movieId, {int limit = 50}) {
    return _collection
        .where('movieId', isEqualTo: movieId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Review.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  // Watches the current user's review for a movie.
  Stream<Review?> watchMine(String uid, int movieId) {
    return _doc(uid, movieId).snapshots().map((doc) {
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return Review.fromMap(doc.id, data);
    });
  }

  // Watches all reviews written by a user.
  Stream<List<Review>> watchByUser(String uid) {
    return _collection
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Review.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  // Gets average rating and review count for a movie.
  Future<RatingSummary> getSummary(int movieId) async {
    try {
      final query = _collection.where('movieId', isEqualTo: movieId);
      final aggregate = await query.aggregate(average('rating'), count()).get();
      final reviewCount = aggregate.count ?? 0;
      final avg = aggregate.getAverage('rating');
      if (reviewCount == 0) return RatingSummary.empty;
      return RatingSummary(average: avg?.toDouble(), count: reviewCount);
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        debugPrint('summary failed (movieId=$movieId): $e');
      }
      throw AppError(friendlyErrorMessage(e), code: e.code);
    }
  }

  // Creates or updates the user's review for a movie.
  Future<void> saveReview({
    required String uid,
    required String userName,
    required Movie movie,
    required double rating,
    required String text,
    required bool hasSpoilers,
  }) async {
    final trimmedText = text.trim();
    final ratingError = validateRating(rating);
    if (ratingError != null) throw AppError(ratingError);
    final textError = validateReviewText(trimmedText);
    if (textError != null) throw AppError(textError);

    final ref = _doc(uid, movie.id);
    try {
      await _firestore.runTransaction((transaction) async {
        final existing = await transaction.get(ref);
        if (existing.exists) {
          final data = existing.data();
          final owner = data?['userId'] as String?;
          if (owner != uid) {
            throw const AppError(
              'You do not have permission for this action.',
              code: 'permission-denied',
            );
          }
          transaction.update(ref, {
            'rating': rating,
            'text': trimmedText,
            'hasSpoilers': hasSpoilers,
            'userName': userName,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          // New review: keep createdAt.
          transaction.set(ref, {
            'movieId': movie.id,
            'movieTitle': movie.title,
            'moviePosterPath': movie.posterPath,
            'userId': uid,
            'userName': userName,
            'rating': rating,
            'text': trimmedText,
            'hasSpoilers': hasSpoilers,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      });
    } on AppError {
      rethrow;
    } on FirebaseException catch (e) {
      throw AppError(friendlyErrorMessage(e), code: e.code);
    }
  }

  // Deletes the user's review for a movie.
  Future<void> deleteReview(String uid, int movieId) async {
    try {
      final ref = _doc(uid, movieId);
      final existing = await ref.get();
      if (!existing.exists) return;
      final owner = existing.data()?['userId'] as String?;
      if (owner != uid) {
        throw const AppError(
          'You do not have permission for this action.',
          code: 'permission-denied',
        );
      }
      await ref.delete();
    } on AppError {
      rethrow;
    } on FirebaseException catch (e) {
      throw AppError(friendlyErrorMessage(e), code: e.code);
    }
  }
}
