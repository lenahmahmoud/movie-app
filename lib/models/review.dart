// Review model for a movie review stored in Firestore.

import 'package:cloud_firestore/cloud_firestore.dart';

class Review {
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
  final int movieId;
  final String movieTitle;
  final String? moviePosterPath;
  final String userId;
  final String userName;
  final double rating;
  final String text;
  final bool hasSpoilers;
  final DateTime? createdAt;
  final DateTime? updatedAt;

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
}

/// Aggregate rating summary for a movie.
class RatingSummary {
  const RatingSummary({required this.average, required this.count});

  final double? average;
  final int count;

  static const RatingSummary empty = RatingSummary(average: null, count: 0);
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
