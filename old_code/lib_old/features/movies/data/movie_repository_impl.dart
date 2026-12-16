import 'package:cinelog/features/movies/data/tmdb_api.dart';
import 'package:cinelog/features/movies/domain/genre.dart';
import 'package:cinelog/features/movies/domain/movie_details.dart';
import 'package:cinelog/features/movies/domain/movie_page.dart';
import 'package:cinelog/features/movies/domain/movie_watch_providers.dart';
import 'package:cinelog/features/movies/domain/movie_repository.dart';

/// TMDB-backed implementation of [MovieRepository].
class MovieRepositoryImpl implements MovieRepository {
  /// Creates a [MovieRepositoryImpl].
  const MovieRepositoryImpl(this._api);

  final TmdbApi _api;

  @override
  Future<MoviePage> trending() => _api.trending();

  @override
  Future<MoviePage> popular(int page) => _api.popular(page);

  @override
  Future<MoviePage> nowPlaying(int page) => _api.nowPlaying(page);

  @override
  Future<MoviePage> topRated(int page) => _api.topRated(page);

  @override
  Future<MoviePage> search(String query, int page) => _api.search(query, page);

  @override
  Future<MovieDetails> details(int id) => _api.details(id);

  @override
  Future<WatchProviderCountry?> watchProviders(int id) =>
      _api.watchProviders(id);

  @override
  Future<List<Genre>> genres() => _api.genres();

  @override
  Future<MoviePage> discover({
    int page = 1,
    int? genreId,
    int? year,
    double? minRating,
    String? sortBy,
    int? minVoteCount,
  }) =>
      _api.discover(
        page: page,
        genreId: genreId,
        year: year,
        minRating: minRating,
        sortBy: sortBy,
        minVoteCount: minVoteCount,
      );
}
