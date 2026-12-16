import 'package:cinelog/core/config/env.dart';
import 'package:cinelog/core/constants.dart';
import 'package:cinelog/core/errors/app_exception.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Dio client for the TMDB API.
///
/// A response interceptor converts every [DioException] into an
/// [AppException], so callers only ever handle [AppException].
class DioClient {
  DioClient._();

  /// Creates a pre-configured [Dio] instance.
  static Dio createDio() {
    final dio = Dio(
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

    dio.interceptors.add(
      InterceptorsWrapper(
        onError: (DioException error, ErrorInterceptorHandler handler) {
          // Convert the Dio error into an AppException so callers never see a
          // raw DioException. Dio's error interceptor receives thrown errors and
          // delivers them as the result of the request.
          throw mapDioException(error);
        },
      ),
    );

    return dio;
  }
}

/// Provides a shared [Dio] client for the TMDB API.
final dioProvider = Provider<Dio>((ref) {
  return DioClient.createDio();
});
