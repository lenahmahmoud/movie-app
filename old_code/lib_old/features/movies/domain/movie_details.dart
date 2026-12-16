import 'package:cinelog/features/movies/domain/cast_member.dart';
import 'package:cinelog/features/movies/domain/movie.dart';

/// Detailed TMDB movie information.
class MovieDetails {
  /// Creates a [MovieDetails].
  const MovieDetails({
    required this.id,
    required this.title,
    required this.posterPath,
    required this.backdropPath,
    required this.overview,
    required this.releaseDate,
    required this.voteAverage,
    required this.tagline,
    required this.runtime,
    required this.voteCount,
    required this.genres,
    required this.cast,
    required this.trailerKey,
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

  /// Movie tagline.
  final String tagline;

  /// Runtime in minutes, or null when unavailable.
  final int? runtime;

  /// Number of TMDB votes.
  final int voteCount;

  /// Genre names.
  final List<String> genres;

  /// Top cast members (max 12).
  final List<CastMember> cast;

  /// YouTube trailer key, or null when unavailable.
  final String? trailerKey;

  /// Parses the release year from [releaseDate], or null when unavailable.
  int? get releaseYear {
    final date = releaseDate;
    if (date == null || date.length < 4) return null;
    final year = int.tryParse(date.substring(0, 4));
    if (year == null || year < 1800 || year > 2100) return null;
    return year;
  }

  /// Creates a [MovieDetails] from a TMDB JSON map.
  factory MovieDetails.fromJson(Map<String, dynamic> json) {
    final genresRaw = json['genres'];
    final genres = <String>[];
    if (genresRaw is List) {
      for (final item in genresRaw) {
        if (item is Map<String, dynamic>) {
          final name = parseTmdbString(item['name']);
          if (name.trim().isNotEmpty) genres.add(name);
        }
      }
    }

    final credits = json['credits'];
    final cast = <CastMember>[];
    if (credits is Map<String, dynamic>) {
      final castRaw = credits['cast'];
      if (castRaw is List) {
        for (final item in castRaw) {
          if (item is Map<String, dynamic>) {
            cast.add(CastMember.fromJson(item));
            if (cast.length >= 12) break;
          }
        }
      }
    }

    String? trailerKey;
    final videos = json['videos'];
    if (videos is Map<String, dynamic>) {
      final results = videos['results'];
      if (results is List) {
        for (final item in results) {
          if (item is Map<String, dynamic>) {
            final site = parseTmdbString(item['site']).toLowerCase();
            final type = parseTmdbString(item['type']).toLowerCase();
            final key = parseTmdbNullableString(item['key']);
            if (site == 'youtube' && type == 'trailer' && key != null) {
              trailerKey = key;
              break;
            }
          }
        }
      }
    }

    final runtimeRaw = json['runtime'];
    final runtime = runtimeRaw == null ? null : parseTmdbInt(runtimeRaw);

    return MovieDetails(
      id: parseTmdbInt(json['id']),
      title: parseTmdbString(json['title'], fallback: 'Untitled'),
      posterPath: parseTmdbNullableString(json['poster_path']),
      backdropPath: parseTmdbNullableString(json['backdrop_path']),
      overview: parseTmdbString(json['overview']),
      releaseDate: parseTmdbNullableString(json['release_date']),
      voteAverage: parseTmdbDouble(json['vote_average']),
      tagline: parseTmdbString(json['tagline']),
      runtime: runtime,
      voteCount: parseTmdbInt(json['vote_count']),
      genres: genres,
      cast: cast,
      trailerKey: trailerKey,
    );
  }

  /// Serializes this movie details object to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'poster_path': posterPath,
      'backdrop_path': backdropPath,
      'overview': overview,
      'release_date': releaseDate,
      'vote_average': voteAverage,
      'tagline': tagline,
      'runtime': runtime,
      'vote_count': voteCount,
      'genres': genres.map((name) => {'name': name}).toList(),
      'credits': {'cast': cast.map((c) => c.toJson()).toList()},
      'videos': {
        'results': [
          if (trailerKey != null)
            {'site': 'YouTube', 'type': 'Trailer', 'key': trailerKey},
        ],
      },
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is MovieDetails &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            title == other.title &&
            posterPath == other.posterPath &&
            backdropPath == other.backdropPath &&
            overview == other.overview &&
            releaseDate == other.releaseDate &&
            voteAverage == other.voteAverage &&
            tagline == other.tagline &&
            runtime == other.runtime &&
            voteCount == other.voteCount &&
            _listEquals(genres, other.genres) &&
            _listEquals(cast, other.cast) &&
            trailerKey == other.trailerKey;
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
    tagline,
    runtime,
    voteCount,
    Object.hashAll(genres),
    Object.hashAll(cast),
    trailerKey,
  );
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
