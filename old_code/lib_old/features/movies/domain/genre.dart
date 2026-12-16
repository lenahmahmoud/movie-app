import 'package:cinelog/features/movies/domain/movie.dart';

/// A TMDB movie genre.
class Genre {
  /// Creates a [Genre].
  const Genre({required this.id, required this.name});

  /// TMDB genre id.
  final int id;

  /// Genre name.
  final String name;

  /// Creates a [Genre] from a TMDB JSON map.
  factory Genre.fromJson(Map<String, dynamic> json) {
    return Genre(
      id: parseTmdbInt(json['id']),
      name: parseTmdbString(json['name'], fallback: 'Unknown'),
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Genre &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            name == other.name;
  }

  @override
  int get hashCode => Object.hash(id, name);
}
