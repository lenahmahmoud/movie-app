import 'package:cinelog/features/movies/domain/movie.dart';

/// A paginated TMDB movie response.
class MoviePage {
  /// Creates a [MoviePage].
  const MoviePage({
    required this.items,
    required this.page,
    required this.totalPages,
  });

  /// Movies in this page.
  final List<Movie> items;

  /// Current page number.
  final int page;

  /// Total number of pages available.
  final int totalPages;

  /// Whether there are more pages after [page].
  bool get hasMore => page < totalPages;

  /// Creates a [MoviePage] from a TMDB list JSON map.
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

  /// Serializes this page to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return {
      'page': page,
      'total_pages': totalPages,
      'results': items.map((m) => m.toJson()).toList(),
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is MoviePage &&
            runtimeType == other.runtimeType &&
            page == other.page &&
            totalPages == other.totalPages &&
            _listEquals(items, other.items);
  }

  @override
  int get hashCode => Object.hash(page, totalPages, Object.hashAll(items));
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
