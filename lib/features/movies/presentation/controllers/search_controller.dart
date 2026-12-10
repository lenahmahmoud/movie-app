import 'dart:async';

import 'package:cinelog/core/utils/debouncer.dart';
import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/movies/domain/movie_page.dart';
import 'package:cinelog/features/movies/domain/search_filters.dart';
import 'package:cinelog/features/movies/presentation/providers/movie_providers.dart';
import 'package:cinelog/features/movies/presentation/providers/search_filter_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Holds the current debounced search query text.
class SearchQueryNotifier extends Notifier<String> {
  final Debouncer _debouncer = Debouncer();

  @override
  String build() {
    ref.onDispose(_debouncer.dispose);
    return '';
  }

  /// Updates the query after a 500ms debounce.
  ///
  /// Queries shorter than 2 characters (trimmed) reset to empty.
  void updateQuery(String value) {
    _debouncer.run(() {
      final trimmed = value.trim();
      state = trimmed.length < 2 ? '' : trimmed;
    }, delay: const Duration(milliseconds: 500));
  }

  /// Clears the query immediately.
  void clear() {
    _debouncer.cancel();
    state = '';
  }
}

/// Provides the current debounced search query.
final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(
  SearchQueryNotifier.new,
);

/// Immutable state for paginated search results.
class SearchResultsState {
  /// Creates [SearchResultsState].
  const SearchResultsState({
    required this.query,
    required this.items,
    required this.page,
    required this.totalPages,
    required this.isLoadingMore,
  });

  /// The query these results belong to.
  final String query;

  /// Loaded movie items.
  final List<Movie> items;

  /// Last loaded page.
  final int page;

  /// Total pages available.
  final int totalPages;

  /// Whether a next-page request is in progress.
  final bool isLoadingMore;

  /// Whether more pages can be loaded.
  bool get hasMore => page < totalPages;

  /// Initial empty state.
  const SearchResultsState.initial()
    : query = '',
      items = const [],
      page = 0,
      totalPages = 0,
      isLoadingMore = false;

  /// Copies with updated fields.
  SearchResultsState copyWith({
    String? query,
    List<Movie>? items,
    int? page,
    int? totalPages,
    bool? isLoadingMore,
  }) {
    return SearchResultsState(
      query: query ?? this.query,
      items: items ?? this.items,
      page: page ?? this.page,
      totalPages: totalPages ?? this.totalPages,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

/// Loads and paginates TMDB search results for the current query.
class SearchResultsNotifier extends AsyncNotifier<SearchResultsState> {
  int _requestToken = 0;
  bool _loadingMore = false;

  @override
  Future<SearchResultsState> build() async {
    final query = ref.watch(searchQueryProvider);
    final filters = ref.watch(searchFiltersProvider);
    _loadingMore = false;
    final hasQuery = query.trim().length >= 2;
    if (!hasQuery && !filters.isActive) {
      return const SearchResultsState.initial();
    }
    return _fetchPage(
      query: query,
      page: 1,
      existing: const [],
      filters: filters,
    );
  }

  bool _isCurrent(String query, SearchFilters filters) {
    return query == ref.read(searchQueryProvider) &&
        filters == ref.read(searchFiltersProvider);
  }

  Future<SearchResultsState> _fetchPage({
    required String query,
    required int page,
    required List<Movie> existing,
    required SearchFilters filters,
  }) async {
    final token = ++_requestToken;
    final hasQuery = query.trim().length >= 2;
    final MoviePage result;
    if (!hasQuery) {
      result = await ref.read(movieRepositoryProvider).discover(
            page: page,
            genreId: filters.genreId,
            year: filters.year,
            minRating: filters.minRating > 0 ? filters.minRating : null,
            sortBy: filters.tmdbSortBy,
            minVoteCount:
                filters.sortBy == SearchSortBy.rating ? 200 : null,
          );
    } else {
      result = await ref.read(movieRepositoryProvider).search(query, page);
    }

    // Ignore outdated responses.
    if (token != _requestToken || !_isCurrent(query, filters)) {
      return state.value ?? SearchResultsState.initial();
    }

    var items = result.items;
    if (hasQuery) {
      items = _applyClientFilters(items, filters);
    }

    final seen = existing.map((m) => m.id).toSet();
    final merged = <Movie>[...existing];
    for (final movie in items) {
      if (seen.add(movie.id)) merged.add(movie);
    }

    return SearchResultsState(
      query: query,
      items: merged,
      page: result.page == 0 ? page : result.page,
      totalPages: result.totalPages,
      isLoadingMore: false,
    );
  }

  List<Movie> _applyClientFilters(List<Movie> items, SearchFilters filters) {
    var filtered = items.where((movie) {
      if (filters.genreId != null &&
          !movie.genreIds.contains(filters.genreId)) {
        return false;
      }
      if (filters.year != null && movie.releaseYear != filters.year) {
        return false;
      }
      if (filters.minRating > 0 && movie.voteAverage < filters.minRating) {
        return false;
      }
      return true;
    }).toList();

    int compare(Movie a, Movie b) {
      int result;
      switch (filters.sortBy) {
        case SearchSortBy.popularity:
          // Search endpoint has no popularity field; keep original order.
          result = 0;
          break;
        case SearchSortBy.rating:
          result = a.voteAverage.compareTo(b.voteAverage);
          break;
        case SearchSortBy.releaseDate:
          final ad = a.releaseDate ?? '';
          final bd = b.releaseDate ?? '';
          result = ad.compareTo(bd);
          break;
      }
      return filters.descending ? -result : result;
    }

    // For popularity sort on search results, keep API order unless user chose ascending.
    if (filters.sortBy == SearchSortBy.popularity && filters.descending) {
      return filtered;
    }
    filtered.sort(compare);
    return filtered;
  }

  /// Loads the next page when available.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || _loadingMore || !current.hasMore) return;
    final query = ref.read(searchQueryProvider);
    final filters = ref.read(searchFiltersProvider);
    final hasQuery = query.trim().length >= 2;
    if (!hasQuery && !filters.isActive) return;
    if (query != current.query) return;

    _loadingMore = true;
    state = AsyncData(current.copyWith(isLoadingMore: true));
    final token = _requestToken;
    try {
      final hasQueryNow = query.trim().length >= 2;
      final MoviePage result;
      if (!hasQueryNow) {
        result = await ref.read(movieRepositoryProvider).discover(
              page: current.page + 1,
              genreId: filters.genreId,
              year: filters.year,
              minRating: filters.minRating > 0 ? filters.minRating : null,
              sortBy: filters.tmdbSortBy,
              minVoteCount:
                  filters.sortBy == SearchSortBy.rating ? 200 : null,
            );
      } else {
        result = await ref
            .read(movieRepositoryProvider)
            .search(query, current.page + 1);
      }

      // Ignore outdated responses or query/filter changes.
      if (token != _requestToken || !_isCurrent(query, filters)) {
        return;
      }
      final latest = state.value ?? current;
      if (query != latest.query) return;

      var items = result.items;
      if (hasQueryNow) {
        items = _applyClientFilters(items, filters);
      }

      final seen = latest.items.map((m) => m.id).toSet();
      final merged = <Movie>[...latest.items];
      for (final movie in items) {
        if (seen.add(movie.id)) merged.add(movie);
      }
      state = AsyncData(
        SearchResultsState(
          query: query,
          items: merged,
          page: result.page == 0 ? current.page + 1 : result.page,
          totalPages: result.totalPages,
          isLoadingMore: false,
        ),
      );
    } catch (e, st) {
      // Preserve previously loaded results on pagination error.
      final latest = state.value ?? current;
      if (_isCurrent(query, filters) && token == _requestToken) {
        state = AsyncData(latest.copyWith(isLoadingMore: false));
        if (latest.items.isEmpty) {
          state = AsyncError(e, st);
        }
      }
    } finally {
      _loadingMore = false;
    }
  }

  /// Retries the current search/discover from page 1.
  Future<void> retry() async {
    final query = ref.read(searchQueryProvider);
    final filters = ref.read(searchFiltersProvider);
    final hasQuery = query.trim().length >= 2;
    if (!hasQuery && !filters.isActive) {
      state = const AsyncData(SearchResultsState.initial());
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetchPage(
        query: query,
        page: 1,
        existing: const [],
        filters: filters,
      ),
    );
  }
}

/// Provides paginated search results for the current query.
final searchResultsProvider =
    AsyncNotifierProvider<SearchResultsNotifier, SearchResultsState>(
      SearchResultsNotifier.new,
    );
