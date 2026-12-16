import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Base class for all application errors.
///
/// Every layer translates SDK errors into an [AppException] so that the UI
/// only ever displays user-friendly messages and never raw exceptions.
sealed class AppException implements Exception {
  /// A human-readable description of the error.
  final String message;

  const AppException(this.message);

  @override
  String toString() => message;
}

/// A network problem (no internet, timeout, dropped connection).
class NetworkException extends AppException {
  const NetworkException(super.message);
}

/// An API error returned by a remote server.
class ApiException extends AppException {
  /// The HTTP status code, when known.
  final int? statusCode;

  const ApiException(super.message, [this.statusCode]);
}

/// An authentication error from Firebase Auth.
class AuthException extends AppException {
  /// The Firebase Auth error code.
  final String code;

  const AuthException(super.message, this.code);
}

/// A requested resource was not found.
class NotFoundException extends AppException {
  const NotFoundException(super.message);
}

/// The current user lacks permission for the operation.
class PermissionException extends AppException {
  const PermissionException(super.message);
}

/// Invalid input supplied by the user.
class ValidationException extends AppException {
  const ValidationException(super.message);
}

/// An unexpected error with no specific mapping.
class UnknownException extends AppException {
  const UnknownException(super.message);
}

/// Maps a [DioException] to an [AppException].
AppException mapDioException(DioException exception) {
  switch (exception.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.connectionError:
      return const NetworkException(
        'A network error occurred. Check your connection.',
      );
    case DioExceptionType.badResponse:
      final statusCode = exception.response?.statusCode;
      final message = exception.response?.statusMessage ?? exception.message;
      if (statusCode == 404) {
        return NotFoundException('The requested item was not found.');
      }
      if (statusCode == 401) {
        return const ApiException('TMDB token is invalid', 401);
      }
      return ApiException(message ?? 'An API error occurred.', statusCode);
    case DioExceptionType.cancel:
      return const NetworkException('The request was cancelled.');
    case DioExceptionType.unknown:
    default:
      return const NetworkException(
        'A network error occurred. Check your connection.',
      );
  }
}

/// Maps a [FirebaseAuthException] to an [AppException].
AppException mapFirebaseAuthException(FirebaseAuthException exception) {
  final message = _firebaseAuthMessage(exception.code);
  return AuthException(message, exception.code);
}

String _firebaseAuthMessage(String code) {
  switch (code) {
    case 'invalid-email':
      return 'Invalid email address.';
    case 'user-disabled':
      return 'This account has been disabled.';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
      return 'Email or password is incorrect.';
    case 'email-already-in-use':
      return 'An account already exists for this email.';
    case 'weak-password':
      return 'Password is too weak.';
    case 'too-many-requests':
      return 'Too many attempts. Please try again later.';
    case 'network-request-failed':
      return 'A network error occurred. Check your connection.';
    case 'requires-recent-login':
      return 'Please sign in again to continue.';
    default:
      return 'Authentication failed.';
  }
}

/// Maps a [FirebaseException] to an [AppException].
AppException mapFirebaseException(FirebaseException exception) {
  if (exception.code == 'permission-denied') {
    return const PermissionException(
      'You do not have permission for this action.',
    );
  }
  if (exception.code == 'unavailable' ||
      exception.code == 'deadline-exceeded') {
    return const NetworkException(
      'A network error occurred. Check your connection.',
    );
  }
  if (exception.code == 'not-found') {
    return const NotFoundException('The requested item was not found.');
  }
  if (kDebugMode) {
    // Log full details (e.g. Firestore index creation link) in debug only.
    debugPrint('FirebaseException(${exception.code}): ${exception.message}');
  }
  return const UnknownException('Something went wrong.');
}

/// Maps any [Object] error to an [AppException].
AppException mapError(Object error, [StackTrace? stackTrace]) {
  if (kDebugMode) {
    debugPrint('Unexpected error: $error');
    if (stackTrace != null) {
      debugPrint(stackTrace.toString());
    }
  }
  if (error is DioException) {
    return mapDioException(error);
  }
  if (error is FirebaseAuthException) {
    return mapFirebaseAuthException(error);
  }
  if (error is FirebaseException) {
    return mapFirebaseException(error);
  }
  return const UnknownException('Something went wrong');
}
