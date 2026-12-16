import 'package:cinelog/features/movies/domain/genre.dart';
import 'package:cinelog/features/movies/domain/movie_details.dart';
import 'package:cinelog/features/movies/domain/movie_page.dart';
import 'package:cinelog/features/movies/domain/movie_watch_providers.dart';

/// Repository contract for TMDB movie data.
abstract class MovieRepository {
  /// Fetches trending movies of the week.
  Future<MoviePage> trending();

  /// Fetches popular movies for [page].
  Future<MoviePage> popular(int page);

  /// Fetches now playing movies for [page].
  Future<MoviePage> nowPlaying(int page);

  /// Fetches top rated movies for [page].
  Future<MoviePage> topRated(int page);

  /// Searches movies by [query] for [page].
  Future<MoviePage> search(String query, int page);

  /// Fetches movie details for [id].
  Future<MovieDetails> details(int id);

  /// Fetches watch providers for [id] in the configured region.
  Future<WatchProviderCountry?> watchProviders(int id);

  /// Fetches the movie genre list.
  Future<List<Genre>> genres();

  /// Discovers movies using filters.
  Future<MoviePage> discover({
    int page = 1,
    int? genreId,
    int? year,
    double? minRating,
    String? sortBy,
    int? minVoteCount,
  });
}
