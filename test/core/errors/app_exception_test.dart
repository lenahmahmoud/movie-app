import 'package:cinelog/core/errors/app_exception.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

RequestOptions _requestOptions() => RequestOptions(
  method: 'get',
  path: '/test',
  baseUrl: 'https://api.themoviedb.org/3',
);

void main() {
  group('mapDioException', () {
    test('connectionTimeout maps to NetworkException', () {
      final error = DioException(
        requestOptions: _requestOptions(),
        type: DioExceptionType.connectionTimeout,
      );
      expect(mapDioException(error), isA<NetworkException>());
    });

    test('connectionError maps to NetworkException', () {
      final error = DioException(
        requestOptions: _requestOptions(),
        type: DioExceptionType.connectionError,
        message: 'boom',
      );
      expect(mapDioException(error), isA<NetworkException>());
    });

    test('sendTimeout maps to NetworkException', () {
      final error = DioException(
        requestOptions: _requestOptions(),
        type: DioExceptionType.sendTimeout,
      );
      expect(mapDioException(error), isA<NetworkException>());
    });

    test('receiveTimeout maps to NetworkException', () {
      final error = DioException(
        requestOptions: _requestOptions(),
        type: DioExceptionType.receiveTimeout,
      );
      expect(mapDioException(error), isA<NetworkException>());
    });

    test('cancel maps to NetworkException', () {
      final error = DioException(
        requestOptions: _requestOptions(),
        type: DioExceptionType.cancel,
      );
      expect(mapDioException(error), isA<NetworkException>());
    });

    test('404 maps to NotFoundException', () {
      final error = DioException(
        requestOptions: _requestOptions(),
        type: DioExceptionType.badResponse,
        response: Response(requestOptions: _requestOptions(), statusCode: 404),
      );
      expect(mapDioException(error), isA<NotFoundException>());
    });

    test('401 maps to ApiException with invalid token message', () {
      final error = DioException(
        requestOptions: _requestOptions(),
        type: DioExceptionType.badResponse,
        response: Response(requestOptions: _requestOptions(), statusCode: 401),
      );
      final result = mapDioException(error);
      expect(result, isA<ApiException>());
      final api = result as ApiException;
      expect(api.statusCode, 401);
      expect(api.message, 'TMDB token is invalid');
    });

    test('500 maps to ApiException', () {
      final error = DioException(
        requestOptions: _requestOptions(),
        type: DioExceptionType.badResponse,
        response: Response(requestOptions: _requestOptions(), statusCode: 500),
      );
      final result = mapDioException(error);
      expect(result, isA<ApiException>());
      final api = result as ApiException;
      expect(api.statusCode, 500);
    });
  });

  group('mapFirebaseAuthException', () {
    test('invalid-email', () {
      final error = FirebaseAuthException(
        code: 'invalid-email',
        message: 'The email address is badly formatted.',
      );
      final result = mapFirebaseAuthException(error);
      expect(result, isA<AuthException>());
      final auth = result as AuthException;
      expect(auth.code, 'invalid-email');
      expect(auth.message, 'Invalid email address.');
    });

    test('user-disabled', () {
      final error = FirebaseAuthException(code: 'user-disabled');
      final result = mapFirebaseAuthException(error);
      final disabled = result as AuthException;
      expect(disabled.message, 'This account has been disabled.');
    });

    test('user-not-found says email or password is incorrect', () {
      final error = FirebaseAuthException(code: 'user-not-found');
      expect(
        (mapFirebaseAuthException(error) as AuthException).message,
        'Email or password is incorrect.',
      );
    });

    test('wrong-password says email or password is incorrect', () {
      final error = FirebaseAuthException(code: 'wrong-password');
      expect(
        (mapFirebaseAuthException(error) as AuthException).message,
        'Email or password is incorrect.',
      );
    });

    test('invalid-credential says email or password is incorrect', () {
      final error = FirebaseAuthException(code: 'invalid-credential');
      expect(
        (mapFirebaseAuthException(error) as AuthException).message,
        'Email or password is incorrect.',
      );
    });

    test('email-already-in-use', () {
      final error = FirebaseAuthException(code: 'email-already-in-use');
      expect(
        (mapFirebaseAuthException(error) as AuthException).message,
        'An account already exists for this email.',
      );
    });

    test('weak-password', () {
      final error = FirebaseAuthException(code: 'weak-password');
      expect(
        (mapFirebaseAuthException(error) as AuthException).message,
        'Password is too weak.',
      );
    });

    test('too-many-requests', () {
      final error = FirebaseAuthException(code: 'too-many-requests');
      expect(
        (mapFirebaseAuthException(error) as AuthException).message,
        'Too many attempts. Please try again later.',
      );
    });

    test('network-request-failed', () {
      final error = FirebaseAuthException(code: 'network-request-failed');
      expect(
        (mapFirebaseAuthException(error) as AuthException).message,
        'A network error occurred. Check your connection.',
      );
    });

    test('requires-recent-login', () {
      final error = FirebaseAuthException(code: 'requires-recent-login');
      expect(
        (mapFirebaseAuthException(error) as AuthException).message,
        'Please sign in again to continue.',
      );
    });

    test('unknown code returns generic message', () {
      final error = FirebaseAuthException(code: 'some-unknown-code');
      expect(
        (mapFirebaseAuthException(error) as AuthException).message,
        'Authentication failed.',
      );
    });
  });

  group('mapFirebaseException', () {
    test('permission-denied maps to PermissionException', () {
      final error = FirebaseException(
        plugin: 'test',
        code: 'permission-denied',
      );
      expect(mapFirebaseException(error), isA<PermissionException>());
    });

    test('unavailable maps to NetworkException', () {
      final error = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unavailable',
      );
      expect(mapFirebaseException(error), isA<NetworkException>());
    });

    test('not-found maps to NotFoundException', () {
      final error = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'not-found',
      );
      expect(mapFirebaseException(error), isA<NotFoundException>());
    });

    test('failed-precondition (index missing) maps to generic UnknownException without URL', () {
      final error = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'failed-precondition',
        message: 'The query requires an index. You can create it here: https://console.firebase.google.com/v1/r/project/x/firestore/indexes?create_composite=abc',
      );
      final mapped = mapFirebaseException(error);
      expect(mapped, isA<UnknownException>());
      expect(mapped.message, 'Something went wrong.');
      expect(mapped.message.contains('https://'), isFalse);
    });

    test('other code maps to UnknownException', () {
      final error = FirebaseException(plugin: 'test', code: 'internal-error');
      expect(mapFirebaseException(error), isA<UnknownException>());
    });
  });

  group('mapError', () {
    test('plain object maps to UnknownException', () {
      final result = mapError('something broke');
      expect(result, isA<UnknownException>());
      final unknown = result as UnknownException;
      expect(unknown.message, 'Something went wrong');
    });

    test('DioException is converted', () {
      final error = DioException(
        requestOptions: _requestOptions(),
        type: DioExceptionType.connectionError,
      );
      expect(mapError(error), isA<NetworkException>());
    });

    test('FirebaseAuthException is converted', () {
      final error = FirebaseAuthException(code: 'wrong-password');
      expect(mapError(error), isA<AuthException>());
    });
  });
}
