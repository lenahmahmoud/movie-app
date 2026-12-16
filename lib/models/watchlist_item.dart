// Watchlist item model for a movie saved by the user.

import 'package:cloud_firestore/cloud_firestore.dart';

enum WatchStatus { planned, watched }

class WatchlistItem {
  const WatchlistItem({
    required this.movieId,
    required this.title,
    required this.posterPath,
    required this.releaseDate,
    required this.voteAverage,
    required this.status,
    required this.addedAt,
    required this.watchedAt,
  });

  final int movieId;
  final String title;
  final String? posterPath;
  final String? releaseDate;
  final double voteAverage;
  final WatchStatus status;
  final DateTime? addedAt;
  final DateTime? watchedAt;

  factory WatchlistItem.fromMap(Map<String, dynamic> map) {
    return WatchlistItem(
      movieId: _asInt(map['movieId']),
      title: _asString(map['title'], fallback: 'Untitled'),
      posterPath: _asNullableString(map['posterPath']),
      releaseDate: _asNullableString(map['releaseDate']),
      voteAverage: _asDouble(map['voteAverage']),
      status: _statusFrom(map['status']),
      addedAt: _asDateTime(map['addedAt']),
      watchedAt: _asDateTime(map['watchedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'movieId': movieId,
      'title': title,
      'posterPath': posterPath,
      'releaseDate': releaseDate,
      'voteAverage': voteAverage,
      'status': status.name,
      'addedAt': addedAt == null ? null : Timestamp.fromDate(addedAt!),
      'watchedAt': watchedAt == null ? null : Timestamp.fromDate(watchedAt!),
    };
  }
}

WatchStatus _statusFrom(Object? value) {
  if (value is String && value == WatchStatus.watched.name) {
    return WatchStatus.watched;
  }
  return WatchStatus.planned;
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
  if (value is String && value.trim().isNotEmpty) return value;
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
