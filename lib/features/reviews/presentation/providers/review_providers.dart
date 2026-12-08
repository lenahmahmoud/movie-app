import 'dart:async';

import 'package:cinelog/features/auth/presentation/providers/auth_providers.dart';
import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/reviews/data/review_repository_impl.dart';
import 'package:cinelog/features/reviews/domain/rating_summary.dart';
import 'package:cinelog/features/reviews/domain/review.dart';
import 'package:cinelog/features/reviews/domain/review_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provides the Firestore-backed review repository.
final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  return ReviewRepositoryImpl(firestore: FirebaseFirestore.instance);
});

/// Watches reviews for a movie.
final movieReviewsProvider = StreamProvider.family<List<Review>, int>((
  ref,
  movieId,
) {
  return ref.watch(reviewRepositoryProvider).watchForMovie(movieId);
});

/// Watches the current user's review for a movie.
final myReviewProvider = StreamProvider.family<Review?, int>((ref, movieId) {
  final auth = ref.watch(authStateProvider);
  final user = auth.value;
  if (user == null) return Stream.value(null);
  return ref.watch(reviewRepositoryProvider).watchMine(user.uid, movieId);
});

/// Watches the current user's reviews.
final myReviewsProvider = StreamProvider<List<Review>>((ref) {
  final auth = ref.watch(authStateProvider);
  final user = auth.value;
  if (user == null) return Stream.value(const <Review>[]);
  return ref.watch(reviewRepositoryProvider).watchByUser(user.uid);
});

/// Loads the aggregate rating summary for a movie.
final ratingSummaryProvider = FutureProvider.family<RatingSummary, int>((
  ref,
  movieId,
) {
  return ref.watch(reviewRepositoryProvider).summary(movieId);
});

/// Async actions for creating/updating/deleting reviews.
class ReviewEditor extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  ReviewRepository get _repo => ref.read(reviewRepositoryProvider);

  String? get _uid => ref.read(authStateProvider).value?.uid;
  String get _userName =>
      ref.read(authStateProvider).value?.displayName ?? 'Anonymous';

  /// Saves (creates or updates) the current user's review for [movie].
  Future<void> save({
    required Movie movie,
    required double rating,
    required String text,
    required bool hasSpoilers,
  }) async {
    final uid = _uid;
    if (uid == null) {
      state = AsyncError(StateError('Not signed in'), StackTrace.current);
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await _repo.save(uid, _userName, movie, rating, text, hasSpoilers);
      // Only the one-shot aggregate summary needs manual refresh.
      // Firestore snapshot streams (movie/my/my-list) update automatically.
      ref.invalidate(ratingSummaryProvider(movie.id));
    });
  }

  /// Deletes the current user's review for [movieId].
  Future<void> delete(int movieId) async {
    final uid = _uid;
    if (uid == null) {
      state = AsyncError(StateError('Not signed in'), StackTrace.current);
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await _repo.delete(uid, movieId);
      // Only the one-shot aggregate summary needs manual refresh.
      // Firestore snapshot streams (movie/my/my-list) update automatically.
      ref.invalidate(ratingSummaryProvider(movieId));
    });
  }
}

/// Provides the review editor actions.
final reviewEditorProvider = AsyncNotifierProvider<ReviewEditor, void>(
  ReviewEditor.new,
);
