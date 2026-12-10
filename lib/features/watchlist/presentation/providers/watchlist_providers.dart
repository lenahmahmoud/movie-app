import 'dart:async';

import 'package:cinelog/features/auth/presentation/providers/auth_providers.dart';
import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/watchlist/data/watchlist_repository_impl.dart';
import 'package:cinelog/features/watchlist/domain/watchlist_item.dart';
import 'package:cinelog/features/watchlist/domain/watchlist_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provides the Firestore-backed watchlist repository.
final watchlistRepositoryProvider = Provider<WatchlistRepository>((ref) {
  return WatchlistRepositoryImpl(firestore: FirebaseFirestore.instance);
});

/// Watches the current user's watchlist as a live stream.
final watchlistProvider = StreamProvider<List<WatchlistItem>>((ref) {
  final auth = ref.watch(authStateProvider);
  final user = auth.value;
  if (user == null) {
    return Stream.value(const <WatchlistItem>[]);
  }
  return ref.watch(watchlistRepositoryProvider).watch(user.uid);
});

/// Watches a single watchlist item for the current user.
final watchlistItemProvider = StreamProvider.family<WatchlistItem?, int>((
  ref,
  movieId,
) {
  final auth = ref.watch(authStateProvider);
  final user = auth.value;
  if (user == null) {
    return Stream.value(null);
  }
  return ref.watch(watchlistRepositoryProvider).watchOne(user.uid, movieId);
});

/// Actions for mutating the current user's watchlist.
class WatchlistActions extends Notifier<AsyncValue<void>> {
  final Set<int> _busyMovieIds = <int>{};

  @override
  AsyncValue<void> build() => const AsyncData(null);

  WatchlistRepository get _repo => ref.read(watchlistRepositoryProvider);

  String? get _uid => ref.read(authStateProvider).value?.uid;

  Future<void> _runForMovie(int movieId, Future<void> Function(String uid) action) async {
    if (_busyMovieIds.contains(movieId)) return;
    final uid = _uid;
    if (uid == null) {
      state = AsyncError(StateError('Not signed in'), StackTrace.current);
      return;
    }
    _busyMovieIds.add(movieId);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => action(uid));
    _busyMovieIds.remove(movieId);
  }

  /// Adds a movie to the current user's watchlist.
  Future<void> add(Movie movie) async {
    await _runForMovie(movie.id, (uid) => _repo.add(uid, movie));
  }

  /// Marks a movie as watched.
  Future<void> setWatched(int movieId) async {
    await _runForMovie(movieId, (uid) => _repo.setStatus(uid, movieId, WatchStatus.watched));
  }

  /// Marks a movie as watched, creating the watchlist entry if needed.
  Future<void> markAsWatched(Movie movie) async {
    await _runForMovie(movie.id, (uid) => _repo.markAsWatched(uid, movie));
  }

  /// Marks a movie as planned.
  Future<void> setPlanned(int movieId) async {
    await _runForMovie(movieId, (uid) => _repo.setStatus(uid, movieId, WatchStatus.planned));
  }

  /// Removes a movie from the watchlist.
  Future<void> remove(int movieId) async {
    await _runForMovie(movieId, (uid) => _repo.remove(uid, movieId));
  }

  /// Restores a previously removed watchlist item.
  Future<void> restore(WatchlistItem item) async {
    await _runForMovie(item.movieId, (uid) => _repo.restore(uid, item));
  }
}

/// Provides watchlist mutation actions.
final watchlistActionsProvider =
    NotifierProvider<WatchlistActions, AsyncValue<void>>(WatchlistActions.new);
