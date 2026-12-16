// Movie model used in lists and search results.
// Parsing is defensive because TMDB fields can be missing or null.

class Movie {
  const Movie({
    required this.id,
    required this.title,
    required this.posterPath,
    required this.backdropPath,
    required this.overview,
    required this.releaseDate,
    required this.voteAverage,
    this.genreIds = const [],
  });

  final int id;
  final String title;
  final String? posterPath;
  final String? backdropPath;
  final String overview;
  final String? releaseDate;
  final double voteAverage;
  final List<int> genreIds;

  /// Gets the release year from the release date string.
  int? get releaseYear {
    final date = releaseDate;
    if (date == null || date.length < 4) return null;
    final year = int.tryParse(date.substring(0, 4));
    if (year == null || year < 1800 || year > 2100) return null;
    return year;
  }

  /// Creates a Movie from a TMDB JSON map.
  factory Movie.fromJson(Map<String, dynamic> json) {
    final genreIdsRaw = json['genre_ids'];
    final genreIds = <int>[];
    if (genreIdsRaw is List) {
      for (final item in genreIdsRaw) {
        genreIds.add(parseTmdbInt(item));
      }
    }
    return Movie(
      id: parseTmdbInt(json['id']),
      title: parseTmdbString(json['title'], fallback: 'Untitled'),
      posterPath: parseTmdbNullableString(json['poster_path']),
      backdropPath: parseTmdbNullableString(json['backdrop_path']),
      overview: parseTmdbString(json['overview']),
      releaseDate: parseTmdbNullableString(json['release_date']),
      voteAverage: parseTmdbDouble(json['vote_average']),
      genreIds: genreIds,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'poster_path': posterPath,
      'backdrop_path': backdropPath,
      'overview': overview,
      'release_date': releaseDate,
      'vote_average': voteAverage,
      'genre_ids': genreIds,
    };
  }
}

/// A paginated TMDB movie response.
class MoviePage {
  const MoviePage({
    required this.items,
    required this.page,
    required this.totalPages,
  });

  final List<Movie> items;
  final int page;
  final int totalPages;

  bool get hasMore => page < totalPages;

  factory MoviePage.fromJson(Map<String, dynamic> json) {
    final resultsRaw = json['results'];
    final items = <Movie>[];
    if (resultsRaw is List) {
      for (final item in resultsRaw) {
        if (item is Map<String, dynamic>) {
          items.add(Movie.fromJson(item));
        }
      }
    }
    return MoviePage(
      items: items,
      page: parseTmdbInt(json['page']),
      totalPages: parseTmdbInt(json['total_pages']),
    );
  }
}

/// Parses a TMDB numeric/string id safely.
int parseTmdbInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

/// Parses a TMDB double safely.
double parseTmdbDouble(Object? value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

/// Parses a TMDB string safely with optional fallback.
String parseTmdbString(Object? value, {String fallback = ''}) {
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty && fallback.isNotEmpty) return fallback;
    return value;
  }
  return fallback;
}

/// Parses a nullable TMDB string, treating empty as null.
String? parseTmdbNullableString(Object? value) {
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    return value;
  }
  return null;
}
