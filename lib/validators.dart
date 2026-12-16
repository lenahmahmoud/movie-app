// Small validation helpers for form fields.
// They return null when the value is OK, or a user-facing message when not.

import 'package:cinelog/constants.dart';

/// Validates an email address.
String? validateEmail(String? value) {
  final email = (value ?? '').trim();
  if (email.isEmpty) return 'Email is required.';
  if (email.length > Constants.emailMaxLength) {
    return 'Email is too long.';
  }
  if (email.split('@').length - 1 != 1) {
    return 'Enter a valid email address.';
  }
  final domain = email.split('@').last;
  if (!domain.contains('.')) {
    return 'Enter a valid email address.';
  }
  return null;
}

/// Validates a password for registration.
String? validateRegisterPassword(String? value) {
  final password = value ?? '';
  if (password.isEmpty) return 'Password is required.';
  if (password.length < Constants.passwordMinLength ||
      password.length > Constants.passwordMaxLength) {
    return 'Password must be ${Constants.passwordMinLength}-${Constants.passwordMaxLength} characters.';
  }
  if (!RegExp(r'[A-Za-z]').hasMatch(password)) {
    return 'Password must contain at least one letter.';
  }
  if (!RegExp(r'[0-9]').hasMatch(password)) {
    return 'Password must contain at least one digit.';
  }
  return null;
}

/// Validates a password for login.
String? validateLoginPassword(String? value) {
  if ((value ?? '').isEmpty) return 'Password is required.';
  return null;
}

/// Validates a display name.
String? validateDisplayName(String? value) {
  final name = (value ?? '').trim();
  if (name.isEmpty) return 'Display name is required.';
  if (name.length < Constants.displayNameMinLength ||
      name.length > Constants.displayNameMaxLength) {
    return 'Display name must be ${Constants.displayNameMinLength}-${Constants.displayNameMaxLength} characters.';
  }
  return null;
}

/// Validates a biography.
String? validateBio(String? value) {
  final bio = (value ?? '').trim();
  if (bio.length > Constants.bioMaxLength) {
    return 'Bio is too long.';
  }
  return null;
}

/// Validates review text.
String? validateReviewText(String? value) {
  final text = value ?? '';
  if (text.length > Constants.reviewTextMaxLength) {
    return 'Review is too long.';
  }
  return null;
}

/// Validates a rating.
String? validateRating(double? value) {
  if (value == null) return 'Rating is required.';
  if (value < Constants.ratingMin || value > Constants.ratingMax) {
    return 'Rating must be between ${Constants.ratingMin} and ${Constants.ratingMax}.';
  }
  if (((value / Constants.ratingStep).round() * Constants.ratingStep - value)
          .abs() >
      1e-6) {
    return 'Rating must be in ${Constants.ratingStep} steps.';
  }
  return null;
}
