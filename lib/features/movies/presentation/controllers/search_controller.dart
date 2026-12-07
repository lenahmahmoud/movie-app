import 'dart:async';

import 'package:cinelog/core/utils/debouncer.dart';
import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/movies/domain/movie_page.dart';
import 'package:cinelog/features/movies/presentation/providers/movie_providers.dart';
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
    _loadingMore = false;
    if (query.trim().length < 2) {
      return const SearchResultsState.initial();
    }
    return _fetchPage(query: query, page: 1, existing: const []);
  }

  Future<SearchResultsState> _fetchPage({
    required String query,
    required int page,
    required List<Movie> existing,
  }) async {
    final token = ++_requestToken;
    final MoviePage result = await ref
        .read(movieRepositoryProvider)
        .search(query, page);
    // Ignore outdated responses.
    if (token != _requestToken || query != ref.read(searchQueryProvider)) {
      return state.value ?? SearchResultsState.initial();
    }
    final seen = existing.map((m) => m.id).toSet();
    final merged = <Movie>[...existing];
    for (final movie in result.items) {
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

  /// Loads the next page when available.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || _loadingMore || !current.hasMore) return;
    final query = ref.read(searchQueryProvider);
    if (query.trim().length < 2 || query != current.query) return;

    _loadingMore = true;
    state = AsyncData(current.copyWith(isLoadingMore: true));
    final token = _requestToken;
    try {
      final MoviePage result = await ref
          .read(movieRepositoryProvider)
          .search(query, current.page + 1);
      // Ignore outdated responses or query changes.
      if (token != _requestToken || query != ref.read(searchQueryProvider)) {
        return;
      }
      final latest = state.value ?? current;
      if (query != latest.query) return;
      final seen = latest.items.map((m) => m.id).toSet();
      final merged = <Movie>[...latest.items];
      for (final movie in result.items) {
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
      if (query == ref.read(searchQueryProvider) && token == _requestToken) {
        state = AsyncData(latest.copyWith(isLoadingMore: false));
        // Expose error transiently via state? Keep results; UI can show snackbar.
        // Store error by setting AsyncError only when there are no results.
        if (latest.items.isEmpty) {
          state = AsyncError(e, st);
        }
      }
    } finally {
      _loadingMore = false;
    }
  }

  /// Retries the current search from page 1.
  Future<void> retry() async {
    final query = ref.read(searchQueryProvider);
    if (query.trim().length < 2) {
      state = const AsyncData(SearchResultsState.initial());
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetchPage(query: query, page: 1, existing: const []),
    );
  }
}

/// Provides paginated search results for the current query.
final searchResultsProvider =
    AsyncNotifierProvider<SearchResultsNotifier, SearchResultsState>(
      SearchResultsNotifier.new,
    );
