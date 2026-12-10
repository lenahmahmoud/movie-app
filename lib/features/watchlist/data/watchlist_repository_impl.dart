import 'package:cinelog/core/constants.dart';
import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/watchlist/domain/watchlist_item.dart';
import 'package:cinelog/features/watchlist/domain/watchlist_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore-backed implementation of [WatchlistRepository].
class WatchlistRepositoryImpl implements WatchlistRepository {
  /// Creates a [WatchlistRepositoryImpl].
  const WatchlistRepositoryImpl({required this.firestore});

  /// Firestore instance.
  final FirebaseFirestore firestore;

  CollectionReference<Map<String, dynamic>> _collection(String uid) {
    return firestore
        .collection(Constants.usersCollection)
        .doc(uid)
        .collection(Constants.watchlistSubcollection);
  }

  DocumentReference<Map<String, dynamic>> _doc(String uid, int movieId) {
    return _collection(uid).doc(movieId.toString());
  }

  @override
  Stream<List<WatchlistItem>> watch(String uid) {
    return _collection(uid)
        .orderBy('addedAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => WatchlistItem.fromMap(doc.data()))
              .toList();
        })
        .handleError((Object error, StackTrace stackTrace) {
          throw mapError(error, stackTrace);
        });
  }

  @override
  Stream<WatchlistItem?> watchOne(String uid, int movieId) {
    return _doc(uid, movieId)
        .snapshots()
        .map((doc) {
          final data = doc.data();
          if (!doc.exists || data == null) return null;
          return WatchlistItem.fromMap(data);
        })
        .handleError((Object error, StackTrace stackTrace) {
          throw mapError(error, stackTrace);
        });
  }

  @override
  Future<void> add(String uid, Movie movie) async {
    try {
      final ref = _doc(uid, movie.id);
      await firestore.runTransaction((transaction) async {
        final existing = await transaction.get(ref);
        if (existing.exists) {
          // Idempotent: do not overwrite status/addedAt/watchedAt.
          return;
        }
        transaction.set(ref, {
          'movieId': movie.id,
          'title': movie.title,
          'posterPath': movie.posterPath,
          'releaseDate': movie.releaseDate,
          'voteAverage': movie.voteAverage,
          'status': WatchStatus.planned.name,
          'addedAt': FieldValue.serverTimestamp(),
          'watchedAt': null,
        });
      });
    } on FirebaseException catch (e) {
      throw mapFirebaseException(e);
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<void> markAsWatched(String uid, Movie movie) async {
    try {
      final ref = _doc(uid, movie.id);
      await firestore.runTransaction((transaction) async {
        final existing = await transaction.get(ref);
        if (existing.exists) {
          transaction.update(ref, {
            'status': WatchStatus.watched.name,
            'watchedAt': FieldValue.serverTimestamp(),
          });
          return;
        }
        transaction.set(ref, {
          'movieId': movie.id,
          'title': movie.title,
          'posterPath': movie.posterPath,
          'releaseDate': movie.releaseDate,
          'voteAverage': movie.voteAverage,
          'status': WatchStatus.watched.name,
          'addedAt': FieldValue.serverTimestamp(),
          'watchedAt': FieldValue.serverTimestamp(),
        });
      });
    } on FirebaseException catch (e) {
      throw mapFirebaseException(e);
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<void> setStatus(String uid, int movieId, WatchStatus status) async {
    try {
      await _doc(uid, movieId).update({
        'status': status.name,
        'watchedAt': status == WatchStatus.watched
            ? FieldValue.serverTimestamp()
            : null,
      });
    } on FirebaseException catch (e) {
      throw mapFirebaseException(e);
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<void> remove(String uid, int movieId) async {
    try {
      await _doc(uid, movieId).delete();
    } on FirebaseException catch (e) {
      throw mapFirebaseException(e);
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<void> restore(String uid, WatchlistItem item) async {
    try {
      await _doc(uid, item.movieId).set({
        'movieId': item.movieId,
        'title': item.title,
        'posterPath': item.posterPath,
        'releaseDate': item.releaseDate,
        'voteAverage': item.voteAverage,
        'status': item.status.name,
        'addedAt': item.addedAt == null
            ? FieldValue.serverTimestamp()
            : Timestamp.fromDate(item.addedAt!),
        'watchedAt': item.watchedAt == null
            ? null
            : Timestamp.fromDate(item.watchedAt!),
      });
    } on FirebaseException catch (e) {
      throw mapFirebaseException(e);
    } catch (e) {
      throw mapError(e);
    }
  }
}
