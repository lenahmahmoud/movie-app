import 'package:cloud_firestore/cloud_firestore.dart';

/// Watchlist status for a saved movie.
enum WatchStatus { planned, watched }

/// A movie saved to a user's watchlist.
class WatchlistItem {
  /// Creates a [WatchlistItem].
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

  /// Creates a [WatchlistItem] from a Firestore map.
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

  /// Serializes this item to a Firestore map.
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

  /// Returns a copy with selected fields replaced.
  WatchlistItem copyWith({
    int? movieId,
    String? title,
    String? posterPath,
    String? releaseDate,
    double? voteAverage,
    WatchStatus? status,
    DateTime? addedAt,
    DateTime? watchedAt,
    bool clearWatchedAt = false,
  }) {
    return WatchlistItem(
      movieId: movieId ?? this.movieId,
      title: title ?? this.title,
      posterPath: posterPath ?? this.posterPath,
      releaseDate: releaseDate ?? this.releaseDate,
      voteAverage: voteAverage ?? this.voteAverage,
      status: status ?? this.status,
      addedAt: addedAt ?? this.addedAt,
      watchedAt: clearWatchedAt ? null : (watchedAt ?? this.watchedAt),
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is WatchlistItem &&
            runtimeType == other.runtimeType &&
            movieId == other.movieId &&
            title == other.title &&
            posterPath == other.posterPath &&
            releaseDate == other.releaseDate &&
            voteAverage == other.voteAverage &&
            status == other.status &&
            addedAt == other.addedAt &&
            watchedAt == other.watchedAt;
  }

  @override
  int get hashCode => Object.hash(
    movieId,
    title,
    posterPath,
    releaseDate,
    voteAverage,
    status,
    addedAt,
    watchedAt,
  );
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
