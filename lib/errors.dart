// Turns technical errors into short messages the user can understand.
// The UI should show these messages, not raw exception text.

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// A simple app error with a user-facing message and an optional code.
/// The code helps screens handle special cases (for example "not-found").
class AppError implements Exception {
  final String message;
  final String code;

  const AppError(this.message, {this.code = ''});

  @override
  String toString() => message;
}

/// Returns a friendly message for any error.
/// This keeps Firebase/Dio details out of the UI.
String friendlyErrorMessage(Object error) {
  if (error is AppError) return error.message;

  if (error is DioException) {
    return _dioMessage(error);
  }

  if (error is FirebaseAuthException) {
    return _authMessage(error.code);
  }

  if (error is FirebaseException) {
    return _firebaseMessage(error);
  }

  return 'Something went wrong';
}

// Maps Dio network/HTTP problems to the same messages as before.
String _dioMessage(DioException error) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.connectionError:
      return 'A network error occurred. Check your connection.';
    case DioExceptionType.badResponse:
      final statusCode = error.response?.statusCode;
      if (statusCode == 404) {
        return 'The requested item was not found.';
      }
      if (statusCode == 401) {
        return 'TMDB token is invalid';
      }
      return error.response?.statusMessage ?? 'An API error occurred.';
    case DioExceptionType.cancel:
      return 'The request was cancelled.';
    case DioExceptionType.unknown:
      return 'A network error occurred. Check your connection.';
    default:
      return 'A network error occurred. Check your connection.';
  }
}

// Maps Firebase Auth error codes to the same messages as before.
String _authMessage(String code) {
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

// Maps Firestore/Firebase errors to friendly messages.
String _firebaseMessage(FirebaseException error) {
  if (error.code == 'permission-denied') {
    return 'You do not have permission for this action.';
  }
  if (error.code == 'unavailable' || error.code == 'deadline-exceeded') {
    return 'A network error occurred. Check your connection.';
  }
  if (error.code == 'not-found') {
    return 'The requested item was not found.';
  }
  if (kDebugMode) {
    debugPrint('FirebaseException(${error.code}): ${error.message}');
  }
  return 'Something went wrong.';
}

/// Returns true when the error means "not found" (used by movie details).
bool isNotFoundError(Object error) {
  if (error is AppError) return error.code == 'not-found';
  if (error is DioException) return error.response?.statusCode == 404;
  if (error is FirebaseException) return error.code == 'not-found';
  return false;
}

/// Returns the Firebase Auth error code when available, otherwise empty string.
/// Used by the delete-account flow to show specific messages.
String authErrorCode(Object error) {
  if (error is AppError && error.code.isNotEmpty) return error.code;
  if (error is FirebaseAuthException) return error.code;
  return '';
}
