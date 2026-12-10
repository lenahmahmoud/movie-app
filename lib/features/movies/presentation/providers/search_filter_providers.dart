import 'package:cinelog/features/movies/domain/search_filters.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Holds the active search filter/sort state.
class SearchFiltersNotifier extends Notifier<SearchFilters> {
  @override
  SearchFilters build() => SearchFilters.initial;

  /// Replaces the current filters.
  void setFilters(SearchFilters filters) {
    state = filters;
  }

  /// Resets filters to defaults.
  void reset() {
    state = SearchFilters.initial;
  }
}

/// Provides the current search filters.
final searchFiltersProvider =
    NotifierProvider<SearchFiltersNotifier, SearchFilters>(
  SearchFiltersNotifier.new,
);
