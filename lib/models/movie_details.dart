// Detailed movie model for the details screen.
// Includes cast and trailer info from TMDB.

import 'package:cinelog/models/movie.dart';

class CastMember {
  const CastMember({
    required this.id,
    required this.name,
    required this.character,
    required this.profilePath,
  });

  final int id;
  final String name;
  final String character;
  final String? profilePath;

  factory CastMember.fromJson(Map<String, dynamic> json) {
    return CastMember(
      id: parseTmdbInt(json['id']),
      name: parseTmdbString(json['name'], fallback: 'Unknown'),
      character: parseTmdbString(json['character']),
      profilePath: parseTmdbNullableString(json['profile_path']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'character': character,
      'profile_path': profilePath,
    };
  }
}

class MovieDetails {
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

  final int id;
  final String title;
  final String? posterPath;
  final String? backdropPath;
  final String overview;
  final String? releaseDate;
  final double voteAverage;
  final String tagline;
  final int? runtime;
  final int voteCount;
  final List<String> genres;
  final List<CastMember> cast;
  final String? trailerKey;

  int? get releaseYear {
    final date = releaseDate;
    if (date == null || date.length < 4) return null;
    final year = int.tryParse(date.substring(0, 4));
    if (year == null || year < 1800 || year > 2100) return null;
    return year;
  }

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
}
