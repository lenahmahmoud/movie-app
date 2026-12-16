// Handles watchlist reads and writes in Firestore.
// Uses the signed-in user's uid and keeps the same document/status rules as before.

import 'package:cinelog/constants.dart';
import 'package:cinelog/errors.dart';
import 'package:cinelog/models/movie.dart';
import 'package:cinelog/models/watchlist_item.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class WatchlistService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _collection(String uid) {
    return _firestore
        .collection(Constants.usersCollection)
        .doc(uid)
        .collection(Constants.watchlistSubcollection);
  }

  DocumentReference<Map<String, dynamic>> _doc(String uid, int movieId) {
    return _collection(uid).doc(movieId.toString());
  }

  // Watches the whole watchlist for a user, newest first.
  Stream<List<WatchlistItem>> watchWatchlist(String uid) {
    return _collection(uid)
        .orderBy('addedAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => WatchlistItem.fromMap(doc.data()))
              .toList();
        });
  }

  // Watches one movie's watchlist item.
  Stream<WatchlistItem?> watchItem(String uid, int movieId) {
    return _doc(uid, movieId).snapshots().map((doc) {
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return WatchlistItem.fromMap(data);
    });
  }

  // Adds a movie as "planned". If it already exists, do nothing (idempotent).
  Future<void> addToWatchlist(String uid, Movie movie) async {
    try {
      final ref = _doc(uid, movie.id);
      await _firestore.runTransaction((transaction) async {
        final existing = await transaction.get(ref);
        if (existing.exists) {
          // Do not overwrite status/addedAt/watchedAt.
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
      throw AppError(friendlyErrorMessage(e), code: e.code);
    }
  }

  // Marks a movie as watched. Creates the item if it doesn't exist yet.
  Future<void> markAsWatched(String uid, Movie movie) async {
    try {
      final ref = _doc(uid, movie.id);
      await _firestore.runTransaction((transaction) async {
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
      throw AppError(friendlyErrorMessage(e), code: e.code);
    }
  }

  // Changes status for an existing watchlist item.
  Future<void> setStatus(String uid, int movieId, WatchStatus status) async {
    try {
      await _doc(uid, movieId).update({
        'status': status.name,
        'watchedAt': status == WatchStatus.watched
            ? FieldValue.serverTimestamp()
            : null,
      });
    } on FirebaseException catch (e) {
      throw AppError(friendlyErrorMessage(e), code: e.code);
    }
  }

  // Removes a movie from the watchlist.
  Future<void> remove(String uid, int movieId) async {
    try {
      await _doc(uid, movieId).delete();
    } on FirebaseException catch (e) {
      throw AppError(friendlyErrorMessage(e), code: e.code);
    }
  }

  // Restores a removed item with the same status and timestamps.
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
      throw AppError(friendlyErrorMessage(e), code: e.code);
    }
  }
}
