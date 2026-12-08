import 'package:cloud_firestore/cloud_firestore.dart';

/// A single user's review for a movie.
class Review {
  /// Creates a [Review].
  const Review({
    required this.id,
    required this.movieId,
    required this.movieTitle,
    required this.moviePosterPath,
    required this.userId,
    required this.userName,
    required this.rating,
    required this.text,
    required this.hasSpoilers,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Firestore document id (`<movieId>_<uid>`).
  final String id;

  /// TMDB movie id.
  final int movieId;

  /// Movie title snapshot.
  final String movieTitle;

  /// Movie poster path snapshot.
  final String? moviePosterPath;

  /// Author user id.
  final String userId;

  /// Author display name snapshot.
  final String userName;

  /// Rating from 0.5 to 5.0 in 0.5 steps.
  final double rating;

  /// Review text (may be empty).
  final String text;

  /// Whether the review contains spoilers.
  final bool hasSpoilers;

  /// Creation time.
  final DateTime? createdAt;

  /// Last update time.
  final DateTime? updatedAt;

  /// Creates a [Review] from a Firestore map.
  factory Review.fromMap(String id, Map<String, dynamic> map) {
    return Review(
      id: id,
      movieId: _asInt(map['movieId']),
      movieTitle: _asString(map['movieTitle'], fallback: 'Untitled'),
      moviePosterPath: _asNullableString(map['moviePosterPath']),
      userId: _asString(map['userId']),
      userName: _asString(map['userName'], fallback: 'Anonymous'),
      rating: _asDouble(map['rating']),
      text: _asString(map['text']),
      hasSpoilers: map['hasSpoilers'] == true,
      createdAt: _asDateTime(map['createdAt']),
      updatedAt: _asDateTime(map['updatedAt']),
    );
  }

  /// Serializes this review to a Firestore map.
  Map<String, dynamic> toMap() {
    return {
      'movieId': movieId,
      'movieTitle': movieTitle,
      'moviePosterPath': moviePosterPath,
      'userId': userId,
      'userName': userName,
      'rating': rating,
      'text': text,
      'hasSpoilers': hasSpoilers,
      'createdAt': createdAt == null ? null : Timestamp.fromDate(createdAt!),
      'updatedAt': updatedAt == null ? null : Timestamp.fromDate(updatedAt!),
    };
  }

  /// Returns a copy with selected fields replaced.
  Review copyWith({
    String? id,
    int? movieId,
    String? movieTitle,
    String? moviePosterPath,
    bool clearMoviePosterPath = false,
    String? userId,
    String? userName,
    double? rating,
    String? text,
    bool? hasSpoilers,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Review(
      id: id ?? this.id,
      movieId: movieId ?? this.movieId,
      movieTitle: movieTitle ?? this.movieTitle,
      moviePosterPath: clearMoviePosterPath
          ? null
          : (moviePosterPath ?? this.moviePosterPath),
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      rating: rating ?? this.rating,
      text: text ?? this.text,
      hasSpoilers: hasSpoilers ?? this.hasSpoilers,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Review &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            movieId == other.movieId &&
            movieTitle == other.movieTitle &&
            moviePosterPath == other.moviePosterPath &&
            userId == other.userId &&
            userName == other.userName &&
            rating == other.rating &&
            text == other.text &&
            hasSpoilers == other.hasSpoilers &&
            createdAt == other.createdAt &&
            updatedAt == other.updatedAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    movieId,
    movieTitle,
    moviePosterPath,
    userId,
    userName,
    rating,
    text,
    hasSpoilers,
    createdAt,
    updatedAt,
  );
}

int _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

double _asDouble(Object? value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

String _asString(Object? value, {String fallback = ''}) {
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty && fallback.isNotEmpty) return fallback;
    return value;
  }
  return fallback;
}

String? _asNullableString(Object? value) {
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    return value;
  }
  return null;
}

DateTime? _asDateTime(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}
