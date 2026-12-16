import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/watchlist/domain/watchlist_item.dart';

/// Repository contract for a user's watchlist.
abstract class WatchlistRepository {
  /// Watches the user's watchlist, newest first.
  Stream<List<WatchlistItem>> watch(String uid);

  /// Watches a single watchlist item by movie id.
  Stream<WatchlistItem?> watchOne(String uid, int movieId);

  /// Adds a movie to the watchlist if it does not already exist.
  Future<void> add(String uid, Movie movie);

  /// Marks a movie as watched. Creates the entry if it does not exist.
  Future<void> markAsWatched(String uid, Movie movie);

  /// Updates the watch status of an existing watchlist item.
  Future<void> setStatus(String uid, int movieId, WatchStatus status);

  /// Removes a movie from the watchlist.
  Future<void> remove(String uid, int movieId);

  /// Restores a previously removed item with its original data.
  Future<void> restore(String uid, WatchlistItem item);
}
