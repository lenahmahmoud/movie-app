import 'package:cinelog/core/network/dio_client.dart';
import 'package:cinelog/features/movies/data/movie_repository_impl.dart';
import 'package:cinelog/features/movies/data/tmdb_api.dart';
import 'package:cinelog/features/movies/domain/movie_details.dart';
import 'package:cinelog/features/movies/domain/movie_page.dart';
import 'package:cinelog/features/movies/domain/movie_watch_providers.dart';
import 'package:cinelog/features/movies/domain/movie_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provides the [MovieRepository] backed by the shared Dio client.
final movieRepositoryProvider = Provider<MovieRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return MovieRepositoryImpl(TmdbApi(dio));
});

/// Fetches trending movies (page 1) for the Home screen.
final trendingProvider = FutureProvider<MoviePage>((ref) {
  return ref.watch(movieRepositoryProvider).trending();
});

/// Fetches popular movies (page 1) for the Home screen.
final popularProvider = FutureProvider<MoviePage>((ref) {
  return ref.watch(movieRepositoryProvider).popular(1);
});

/// Fetches now playing movies (page 1) for the Home screen.
final nowPlayingProvider = FutureProvider<MoviePage>((ref) {
  return ref.watch(movieRepositoryProvider).nowPlaying(1);
});

/// Fetches top rated movies (page 1) for the Home screen.
final topRatedProvider = FutureProvider<MoviePage>((ref) {
  return ref.watch(movieRepositoryProvider).topRated(1);
});

/// Fetches TMDB movie details by id.
final movieDetailsProvider = FutureProvider.family<MovieDetails, int>((
  ref,
  id,
) {
  return ref.watch(movieRepositoryProvider).details(id);
});

/// Fetches TMDB watch providers for a movie by id.
final watchProvidersProvider =
    FutureProvider.family<WatchProviderCountry?, int>((ref, id) {
  return ref.watch(movieRepositoryProvider).watchProviders(id);
});
