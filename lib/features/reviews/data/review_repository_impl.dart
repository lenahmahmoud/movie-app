import 'package:cinelog/core/constants.dart';
import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/core/utils/validators.dart';
import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/reviews/domain/rating_summary.dart';
import 'package:cinelog/features/reviews/domain/review.dart';
import 'package:cinelog/features/reviews/domain/review_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Firestore-backed implementation of [ReviewRepository].
class ReviewRepositoryImpl implements ReviewRepository {
  /// Creates a [ReviewRepositoryImpl].
  const ReviewRepositoryImpl({required this.firestore});

  /// Firestore instance.
  final FirebaseFirestore firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      firestore.collection(Constants.reviewsCollection);

  DocumentReference<Map<String, dynamic>> _doc(String uid, int movieId) =>
      _collection.doc('${movieId}_$uid');

  @override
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
        )
        .handleError((Object error, StackTrace stackTrace) {
          if (kDebugMode) {
            debugPrint('watchForMovie failed (movieId=$movieId): $error');
          }
          throw mapError(error, stackTrace);
        });
  }

  @override
  Stream<Review?> watchMine(String uid, int movieId) {
    return _doc(uid, movieId)
        .snapshots()
        .map((doc) {
          final data = doc.data();
          if (!doc.exists || data == null) return null;
          return Review.fromMap(doc.id, data);
        })
        .handleError((Object error, StackTrace stackTrace) {
          if (kDebugMode) {
            debugPrint('watchMine failed (movieId=$movieId): $error');
          }
          throw mapError(error, stackTrace);
        });
  }

  @override
  Stream<List<Review>> watchByUser(String uid) {
    return _collection
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Review.fromMap(doc.id, doc.data()))
              .toList(),
        )
        .handleError((Object error, StackTrace stackTrace) {
          if (kDebugMode) {
            debugPrint('watchByUser failed (uid=$uid): $error');
          }
          throw mapError(error, stackTrace);
        });
  }

  @override
  Future<RatingSummary> summary(int movieId) async {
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
      throw mapFirebaseException(e);
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<void> save(
    String uid,
    String userName,
    Movie movieOrStub,
    double rating,
    String text,
    bool hasSpoilers,
  ) async {
    final trimmedText = text.trim();
    final ratingError = validateRating(rating);
    if (ratingError != null) throw ValidationException(ratingError);
    final textError = validateReviewText(trimmedText);
    if (textError != null) throw ValidationException(textError);

    final ref = _doc(uid, movieOrStub.id);
    try {
      await firestore.runTransaction((transaction) async {
        final existing = await transaction.get(ref);
        if (existing.exists) {
          final data = existing.data();
          final owner = data?['userId'] as String?;
          if (owner != uid) {
            throw const PermissionException(
              'You do not have permission for this action.',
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
          transaction.set(ref, {
            'movieId': movieOrStub.id,
            'movieTitle': movieOrStub.title,
            'moviePosterPath': movieOrStub.posterPath,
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
    } on AppException {
      rethrow;
    } on FirebaseException catch (e) {
      throw mapFirebaseException(e);
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<void> delete(String uid, int movieId) async {
    try {
      final ref = _doc(uid, movieId);
      final existing = await ref.get();
      if (!existing.exists) return;
      final owner = existing.data()?['userId'] as String?;
      if (owner != uid) {
        throw const PermissionException(
          'You do not have permission for this action.',
        );
      }
      await ref.delete();
    } on AppException {
      rethrow;
    } on FirebaseException catch (e) {
      throw mapFirebaseException(e);
    } catch (e) {
      throw mapError(e);
    }
  }
}
