// Genre model from TMDB.

import 'package:cinelog/models/movie.dart';

class Genre {
  const Genre({required this.id, required this.name});

  final int id;
  final String name;

  factory Genre.fromJson(Map<String, dynamic> json) {
    return Genre(
      id: parseTmdbInt(json['id']),
      name: parseTmdbString(json['name'], fallback: 'Unknown'),
    );
  }
}
