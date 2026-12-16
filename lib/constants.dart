// App-wide constants: Firestore names, TMDB settings, and validation limits.
// Keep these values the same as the original app so data and API calls match.

class Constants {
  Constants._();

  /// Firestore top-level collection for user profiles.
  static const String usersCollection = 'users';

  /// Firestore subcollection of a user document holding watchlist entries.
  static const String watchlistSubcollection = 'watchlist';

  /// Firestore top-level collection for movie reviews.
  static const String reviewsCollection = 'reviews';

  /// TMDB API base URL.
  static const String tmdbBaseUrl = 'https://api.themoviedb.org/3';

  /// Base URL for TMDB poster/backdrop images.
  static const String tmdbImageBaseUrl = 'https://image.tmdb.org/t/p/';

  /// Poster size used in lists.
  static const String imageSizeW185 = 'w185';

  /// Poster size used on detail screens.
  static const String imageSizeW500 = 'w500';

  /// Backdrop size used on detail screens.
  static const String imageSizeW780 = 'w780';

  /// Maximum length of an email address.
  static const int emailMaxLength = 254;

  /// Minimum password length (inclusive).
  static const int passwordMinLength = 8;

  /// Maximum password length (inclusive).
  static const int passwordMaxLength = 64;

  /// Minimum display name length (inclusive).
  static const int displayNameMinLength = 2;

  /// Maximum display name length (inclusive).
  static const int displayNameMaxLength = 40;

  /// Maximum bio length (inclusive).
  static const int bioMaxLength = 160;

  /// Maximum review text length (inclusive).
  static const int reviewTextMaxLength = 2000;

  /// Minimum rating (inclusive).
  static const double ratingMin = 0.5;

  /// Maximum rating (inclusive).
  static const double ratingMax = 5.0;

  /// Rating step (ratings are multiples of 0.5).
  static const double ratingStep = 0.5;

  /// Number of items per TMDB page.
  static const int tmdbPageSize = 20;

  /// App version shown in Settings.
  static const String appVersion = '1.0.0';
}
