// Loads movie data from the TMDB API.
// Uses the same endpoints, headers, and timeouts as the original app.

import 'package:cinelog/constants.dart';
import 'package:cinelog/errors.dart';
import 'package:cinelog/main.dart';
import 'package:cinelog/models/genre.dart';
import 'package:cinelog/models/movie.dart';
import 'package:cinelog/models/movie_details.dart';
import 'package:cinelog/models/watch_provider.dart';
import 'package:dio/dio.dart';

class MovieService {
  MovieService() : _dio = _createDio();

  final Dio _dio;

  // Creates a Dio client with the same settings as the original app.
  static Dio _createDio() {
    return Dio(
      BaseOptions(
        baseUrl: Constants.tmdbBaseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        queryParameters: {'language': 'en-US'},
        headers: {
          'Authorization': 'Bearer $tmdbReadToken',
          'Accept': 'application/json',
        },
      ),
    );
  }

  // Helper to GET JSON and turn Dio errors into friendly AppErrors.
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
      throw const AppError('Unexpected TMDB response format.');
    } on DioException catch (e) {
      // Convert to AppError so screens show a friendly message.
      if (e.response?.statusCode == 404) {
        throw const AppError(
          'The requested item was not found.',
          code: 'not-found',
        );
      }
      if (e.response?.statusCode == 401) {
        throw const AppError('TMDB token is invalid', code: 'unauthorized');
      }
      throw AppError(friendlyErrorMessage(e));
    } on AppError {
      rethrow;
    } catch (_) {
      throw const AppError('Something went wrong');
    }
  }

  Future<MoviePage> getTrending() async {
    final data = await _getJson('/trending/movie/week');
    return MoviePage.fromJson(data);
  }

  Future<MoviePage> getPopular({int page = 1}) async {
    final data = await _getJson('/movie/popular', query: {'page': page});
    return MoviePage.fromJson(data);
  }

  Future<MoviePage> getNowPlaying({int page = 1}) async {
    final data = await _getJson('/movie/now_playing', query: {'page': page});
    return MoviePage.fromJson(data);
  }

  Future<MoviePage> getTopRated({int page = 1}) async {
    final data = await _getJson('/movie/top_rated', query: {'page': page});
    return MoviePage.fromJson(data);
  }

  Future<MoviePage> searchMovies(String query, {int page = 1}) async {
    final data = await _getJson(
      '/search/movie',
      query: {'query': query, 'page': page, 'include_adult': false},
    );
    return MoviePage.fromJson(data);
  }

  Future<List<Genre>> getGenres() async {
    final data = await _getJson('/genre/movie/list');
    final raw = data['genres'];
    if (raw is! List) return const <Genre>[];
    final genres = <Genre>[];
    for (final item in raw) {
      if (item is Map<String, dynamic>) {
        genres.add(Genre.fromJson(item));
      } else if (item is Map) {
        genres.add(
          Genre.fromJson(
            item.map((key, value) => MapEntry(key.toString(), value)),
          ),
        );
      }
    }
    return genres;
  }

  Future<MoviePage> discoverMovies({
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
      'with_genres': ?genreId,
      'primary_release_year': ?year,
      if (minRating != null && minRating > 0) 'vote_average.gte': minRating,
      if (sortBy != null && sortBy.isNotEmpty) 'sort_by': sortBy,
      if (minVoteCount != null && minVoteCount > 0)
        'vote_count.gte': minVoteCount,
    };
    final data = await _getJson('/discover/movie', query: query);
    return MoviePage.fromJson(data);
  }

  Future<MovieDetails> getMovieDetails(int id) async {
    final data = await _getJson(
      '/movie/$id',
      query: {'append_to_response': 'credits,videos'},
    );
    return MovieDetails.fromJson(data);
  }

  Future<WatchProviderCountry?> getWatchProviders(int id) async {
    final data = await _getJson('/movie/$id/watch/providers');
    return WatchProviderCountry.fromTmdbResults(
      data,
      region: watchProvidersRegion,
    );
  }
}
