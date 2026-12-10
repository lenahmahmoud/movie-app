/// Sort options for discover/search results.
enum SearchSortBy { popularity, rating, releaseDate }

/// Immutable filter state for the Search screen.
class SearchFilters {
  /// Creates [SearchFilters].
  const SearchFilters({
    this.genreId,
    this.year,
    this.minRating = 0,
    this.sortBy = SearchSortBy.popularity,
    this.descending = true,
  });

  /// Selected genre id, or null for any genre.
  final int? genreId;

  /// Selected release year, or null for any year.
  final int? year;

  /// Minimum vote average (0-9). 0 means "Any".
  final double minRating;

  /// Sort field.
  final SearchSortBy sortBy;

  /// Whether sorting is descending.
  final bool descending;

  /// Default filters (no active filter, default sort).
  static const SearchFilters initial = SearchFilters();

  /// Whether any filter (not sort) is active.
  bool get hasActiveFilters => genreId != null || year != null || minRating > 0;

  /// Whether sort differs from default.
  bool get hasNonDefaultSort =>
      sortBy != SearchSortBy.popularity || descending != true;

  /// Whether any filter or non-default sort is active.
  bool get isActive => hasActiveFilters || hasNonDefaultSort;

  /// TMDB sort_by value for discover requests.
  String get tmdbSortBy {
    final dir = descending ? 'desc' : 'asc';
    switch (sortBy) {
      case SearchSortBy.popularity:
        return 'popularity.$dir';
      case SearchSortBy.rating:
        return 'vote_average.$dir';
      case SearchSortBy.releaseDate:
        return 'primary_release_date.$dir';
    }
  }

  /// Returns a copy with updated fields.
  SearchFilters copyWith({
    Object? genreId = _sentinel,
    Object? year = _sentinel,
    double? minRating,
    SearchSortBy? sortBy,
    bool? descending,
  }) {
    return SearchFilters(
      genreId: identical(genreId, _sentinel) ? this.genreId : genreId as int?,
      year: identical(year, _sentinel) ? this.year : year as int?,
      minRating: minRating ?? this.minRating,
      sortBy: sortBy ?? this.sortBy,
      descending: descending ?? this.descending,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SearchFilters &&
            runtimeType == other.runtimeType &&
            genreId == other.genreId &&
            year == other.year &&
            minRating == other.minRating &&
            sortBy == other.sortBy &&
            descending == other.descending;
  }

  @override
  int get hashCode => Object.hash(genreId, year, minRating, sortBy, descending);
}

const Object _sentinel = Object();
