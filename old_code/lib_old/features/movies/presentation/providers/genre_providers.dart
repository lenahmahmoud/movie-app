import 'package:cinelog/features/movies/domain/genre.dart';
import 'package:cinelog/features/movies/presentation/providers/movie_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Fetches and caches the TMDB movie genre list.
final movieGenresProvider = FutureProvider<List<Genre>>((ref) {
  return ref.watch(movieRepositoryProvider).genres();
});

/// Selected genre id for the Home screen filter. Null means "All".
class SelectedHomeGenreNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  /// Selects a genre id, or null for "All".
  void select(int? genreId) {
    state = genreId;
  }
}

/// Provides the selected Home genre filter (null = All).
final selectedHomeGenreProvider =
    NotifierProvider<SelectedHomeGenreNotifier, int?>(
  SelectedHomeGenreNotifier.new,
);
