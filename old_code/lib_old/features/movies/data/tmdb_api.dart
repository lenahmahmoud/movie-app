import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/features/movies/domain/genre.dart';
import 'package:cinelog/features/movies/domain/movie_details.dart';
import 'package:cinelog/features/movies/domain/movie_page.dart';
import 'package:cinelog/features/movies/domain/movie_watch_providers.dart';
import 'package:dio/dio.dart';

/// TMDB API client using the shared Dio instance.
class TmdbApi {
  /// Creates a [TmdbApi].
  const TmdbApi(this._dio);

  final Dio _dio;

  /// Fetches trending movies of the week.
  Future<MoviePage> trending() async {
    final data = await _getJson('/trending/movie/week');
    return MoviePage.fromJson(data);
  }

  /// Fetches popular movies for [page].
  Future<MoviePage> popular(int page) async {
    final data = await _getJson('/movie/popular', query: {'page': page});
    return MoviePage.fromJson(data);
  }

  /// Fetches now playing movies for [page].
  Future<MoviePage> nowPlaying(int page) async {
    final data = await _getJson('/movie/now_playing', query: {'page': page});
    return MoviePage.fromJson(data);
  }

  /// Fetches top rated movies for [page].
  Future<MoviePage> topRated(int page) async {
    final data = await _getJson('/movie/top_rated', query: {'page': page});
    return MoviePage.fromJson(data);
  }

  /// Searches movies by [query] for [page].
  Future<MoviePage> search(String query, int page) async {
    final data = await _getJson(
      '/search/movie',
      query: {'query': query, 'page': page, 'include_adult': false},
    );
    return MoviePage.fromJson(data);
  }

  /// Fetches the TMDB movie genre list.
  Future<List<Genre>> genres() async {
    final data = await _getJson('/genre/movie/list');
    final raw = data['genres'];
    if (raw is! List) return const <Genre>[];
    final genres = <Genre>[];
    for (final item in raw) {
      if (item is Map<String, dynamic>) {
        genres.add(Genre.fromJson(item));
      } else if (item is Map) {
        genres.add(
          Genre.fromJson(item.map((key, value) => MapEntry(key.toString(), value))),
        );
      }
    }
    return genres;
  }

  /// Discovers movies using TMDB discover filters.
  Future<MoviePage> discover({
    int page = 1,
    int? genreId,
    int? year,
    double? minRating,
    String? sortBy,
    int? minVoteCount,
  }) async {
    final query = <String, dynamic>{
      'page': page,
      'include_adult': false,
      if (genreId != null) 'with_genres': genreId,
      if (year != null) 'primary_release_year': year,
      if (minRating != null && minRating > 0) 'vote_average.gte': minRating,
      if (sortBy != null && sortBy.isNotEmpty) 'sort_by': sortBy,
      if (minVoteCount != null && minVoteCount > 0) 'vote_count.gte': minVoteCount,
    };
    final data = await _getJson('/discover/movie', query: query);
    return MoviePage.fromJson(data);
  }

  /// Fetches movie details for [id], including credits and videos.
  Future<MovieDetails> details(int id) async {
    final data = await _getJson(
      '/movie/$id',
      query: {'append_to_response': 'credits,videos'},
    );
    return MovieDetails.fromJson(data);
  }

  /// Fetches watch providers for [id] in the configured region.
  Future<WatchProviderCountry?> watchProviders(int id) async {
    final data = await _getJson('/movie/$id/watch/providers');
    return WatchProviderCountry.fromTmdbResults(
      data,
      region: watchProvidersRegion,
    );
  }

  Future<Map<String, dynamic>> _getJson(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    try {
      final response = await _dio.get<dynamic>(path, queryParameters: query);
      final data = response.data;
      if (data is Map<String, dynamic>) return data;
      if (data is Map) {
        return data.map((key, value) => MapEntry(key.toString(), value));
      }
      throw const ApiException('Unexpected TMDB response format.');
    } on DioException catch (e) {
      // The shared Dio interceptor throws AppException, but in case a raw
      // DioException escapes, map it defensively.
      throw mapDioException(e);
    } on AppException {
      rethrow;
    } catch (_) {
      throw const UnknownException('Something went wrong');
    }
  }
}
