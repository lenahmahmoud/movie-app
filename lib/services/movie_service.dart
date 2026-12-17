// Loads movie data from the TMDB API.
// Uses the same endpoints, headers, and timeouts as the original app.

import 'package:cinelog/constants.dart';
import 'package:cinelog/errors.dart';
import 'package:cinelog/main.dart';
import 'package:cinelog/models/movie.dart';
import 'package:cinelog/models/movie_details.dart';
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

  Future<MovieDetails> getMovieDetails(int id) async {
    final data = await _getJson(
      '/movie/$id',
      query: {'append_to_response': 'credits'},
    );
    return MovieDetails.fromJson(data);
  }
}
