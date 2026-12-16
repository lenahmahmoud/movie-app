import 'package:cinelog/features/movies/domain/movie.dart';

/// A cast member from a TMDB movie.
class CastMember {
  /// Creates a [CastMember].
  const CastMember({
    required this.id,
    required this.name,
    required this.character,
    required this.profilePath,
  });

  /// TMDB person id.
  final int id;

  /// Actor name.
  final String name;

  /// Character name.
  final String character;

  /// Profile image path, or null when unavailable.
  final String? profilePath;

  /// Creates a [CastMember] from a TMDB JSON map.
  factory CastMember.fromJson(Map<String, dynamic> json) {
    return CastMember(
      id: parseTmdbInt(json['id']),
      name: parseTmdbString(json['name'], fallback: 'Unknown'),
      character: parseTmdbString(json['character']),
      profilePath: parseTmdbNullableString(json['profile_path']),
    );
  }

  /// Serializes this cast member to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'character': character,
      'profile_path': profilePath,
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is CastMember &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            name == other.name &&
            character == other.character &&
            profilePath == other.profilePath;
  }

  @override
  int get hashCode => Object.hash(id, name, character, profilePath);
}
