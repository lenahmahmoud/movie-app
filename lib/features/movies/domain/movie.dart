/// A TMDB movie summary used in lists and discovery sections.
class Movie {
  /// Creates a [Movie].
  const Movie({
    required this.id,
    required this.title,
    required this.posterPath,
    required this.backdropPath,
    required this.overview,
    required this.releaseDate,
    required this.voteAverage,
  });

  /// TMDB movie id.
  final int id;

  /// Movie title.
  final String title;

  /// Poster image path, or null when unavailable.
  final String? posterPath;

  /// Backdrop image path, or null when unavailable.
  final String? backdropPath;

  /// Movie overview text.
  final String overview;

  /// Release date as returned by TMDB (YYYY-MM-DD), or null.
  final String? releaseDate;

  /// TMDB average vote (0-10).
  final double voteAverage;

  /// Parses the release year from [releaseDate], or null when unavailable.
  int? get releaseYear {
    final date = releaseDate;
    if (date == null || date.length < 4) return null;
    final year = int.tryParse(date.substring(0, 4));
    if (year == null || year < 1800 || year > 2100) return null;
    return year;
  }

  /// Creates a [Movie] from a TMDB JSON map.
  factory Movie.fromJson(Map<String, dynamic> json) {
    return Movie(
      id: _asInt(json['id']),
      title: _asString(json['title'], fallback: 'Untitled'),
      posterPath: _asNullableString(json['poster_path']),
      backdropPath: _asNullableString(json['backdrop_path']),
      overview: _asString(json['overview']),
      releaseDate: _asNullableString(json['release_date']),
      voteAverage: _asDouble(json['vote_average']),
    );
  }

  /// Serializes this movie to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'poster_path': posterPath,
      'backdrop_path': backdropPath,
      'overview': overview,
      'release_date': releaseDate,
      'vote_average': voteAverage,
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Movie &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            title == other.title &&
            posterPath == other.posterPath &&
            backdropPath == other.backdropPath &&
            overview == other.overview &&
            releaseDate == other.releaseDate &&
            voteAverage == other.voteAverage;
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    posterPath,
    backdropPath,
    overview,
    releaseDate,
    voteAverage,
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

/// Parses a TMDB numeric/string id safely.
int parseTmdbInt(Object? value) => _asInt(value);

/// Parses a TMDB double safely.
double parseTmdbDouble(Object? value) => _asDouble(value);

/// Parses a TMDB string safely with optional fallback.
String parseTmdbString(Object? value, {String fallback = ''}) =>
    _asString(value, fallback: fallback);

/// Parses a nullable TMDB string, treating empty as null.
String? parseTmdbNullableString(Object? value) => _asNullableString(value);
