// Search screen for finding movies on TMDB.
// Supports debounce, filters, pagination, and loading/empty/error states.
// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:cinelog/errors.dart';
import 'package:cinelog/models/genre.dart';
import 'package:cinelog/models/movie.dart';
import 'package:cinelog/models/search_filters.dart';
import 'package:cinelog/screens/movie_details_screen.dart';
import 'package:cinelog/services/movie_service.dart';
import 'package:cinelog/widgets/empty_view.dart';
import 'package:cinelog/widgets/error_view.dart';
import 'package:cinelog/widgets/loading_view.dart';
import 'package:cinelog/widgets/movie_card.dart';
import 'package:material_ui/material_ui.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final MovieService _movieService = MovieService();
  late final TextEditingController _controller;
  late final ScrollController _scrollController;

  Timer? _debounce;
  int _requestToken = 0;
  bool _isLoadingMore = false;

  String _query = '';
  SearchFilters _filters = SearchFilters.initial;
  List<Genre> _genres = const [];

  bool _isLoading = false;
  Object? _error;
  List<Movie> _items = const [];
  int _page = 0;
  int _totalPages = 0;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _scrollController = ScrollController()..addListener(_onScroll);
    _loadGenres();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadGenres() async {
    try {
      final genres = await _movieService.getGenres();
      if (!mounted) return;
      setState(() => _genres = genres);
    } catch (_) {
      // Filters can still work with "Any" only.
    }
  }

  bool get _hasQuery => _query.trim().length >= 2;
  bool get _hasActiveFilters => _filters.isActive;

  void _onQueryChanged(String value) {
    setState(() {}); // rebuild to show/hide clear button
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      final trimmed = value.trim();
      final nextQuery = trimmed.length < 2 ? '' : trimmed;
      if (nextQuery == _query) {
        // Even if same query, filters might require no change; just ignore.
        _triggerSearch(reset: true);
        return;
      }
      _query = nextQuery;
      _triggerSearch(reset: true);
    });
  }

  void _clear() {
    _debounce?.cancel();
    _controller.clear();
    setState(() {
      _query = '';
      _items = const [];
      _page = 0;
      _totalPages = 0;
      _error = null;
      _isLoading = false;
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 300) {
      _loadMore();
    }
  }

  Future<void> _openFilters() async {
    final result = await showModalBottomSheet<dynamic>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _SearchFiltersSheet(
        initial: _filters,
        genres: _genres,
      ),
    );
    if (result is SearchFilters) {
      setState(() => _filters = result);
      _triggerSearch(reset: true);
    }
  }

  void _triggerSearch({required bool reset}) {
    if (!_hasQuery && !_hasActiveFilters) {
      setState(() {
        _items = const [];
        _page = 0;
        _totalPages = 0;
        _error = null;
        _isLoading = false;
      });
      return;
    }
    _fetchPage(page: 1, reset: reset);
  }

  Future<void> _fetchPage({required int page, required bool reset}) async {
    final token = ++_requestToken;
    final query = _query;
    final filters = _filters;
    setState(() {
      _isLoading = true;
      _error = null;
      if (reset) {
        _items = const [];
        _page = 0;
        _totalPages = 0;
      }
    });

    try {
      final result = await _requestMovies(query: query, filters: filters, page: page);

      // Ignore outdated responses.
      if (token != _requestToken) return;
      if (query != _query || filters != _filters) return;

      var items = result.items;
      if (_hasQuery) {
        items = _applyClientFilters(items, filters);
      }

      final seen = <int>{for (final m in _items) m.id};
      final merged = <Movie>[..._items];
      for (final movie in items) {
        if (seen.add(movie.id)) merged.add(movie);
      }

      if (!mounted) return;
      setState(() {
        _items = merged;
        _page = result.page == 0 ? page : result.page;
        _totalPages = result.totalPages;
        _isLoading = false;
      });
    } catch (e) {
      if (token != _requestToken) return;
      if (!mounted) return;
      setState(() {
        _error = e;
        _isLoading = false;
      });
    }
  }

  Future<MoviePage> _requestMovies({
    required String query,
    required SearchFilters filters,
    required int page,
  }) {
    final hasQuery = query.trim().length >= 2;
    if (!hasQuery) {
      return _movieService.discoverMovies(
        page: page,
        genreId: filters.genreId,
        year: filters.year,
        minRating: filters.minRating > 0 ? filters.minRating : null,
        sortBy: filters.tmdbSortBy,
        minVoteCount: filters.sortBy == SearchSortBy.rating ? 200 : null,
      );
    }
    return _movieService.searchMovies(query, page: page);
  }

  List<Movie> _applyClientFilters(List<Movie> items, SearchFilters filters) {
    var filtered = items.where((movie) {
      if (filters.genreId != null && !movie.genreIds.contains(filters.genreId)) {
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

    if (filters.sortBy == SearchSortBy.popularity && filters.descending) {
      return filtered;
    }
    filtered.sort(compare);
    return filtered;
  }

  Future<void> _loadMore() async {
    if (_isLoading || _isLoadingMore) return;
    if (_page >= _totalPages) return;
    if (!_hasQuery && !_hasActiveFilters) return;

    final token = _requestToken;
    final query = _query;
    final filters = _filters;
    setState(() => _isLoadingMore = true);

    try {
      final result = await _requestMovies(
        query: query,
        filters: filters,
        page: _page + 1,
      );
      if (token != _requestToken) return;
      if (query != _query || filters != _filters) return;

      var items = result.items;
      if (query.trim().length >= 2) {
        items = _applyClientFilters(items, filters);
      }

      final seen = <int>{for (final m in _items) m.id};
      final merged = <Movie>[..._items];
      for (final movie in items) {
        if (seen.add(movie.id)) merged.add(movie);
      }

      if (!mounted) return;
      setState(() {
        _items = merged;
        _page = result.page == 0 ? _page + 1 : result.page;
        _totalPages = result.totalPages;
        _isLoadingMore = false;
      });
    } catch (_) {
      if (token != _requestToken) return;
      if (!mounted) return;
      // Keep already loaded results on pagination error.
      setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _retry() async {
    _triggerSearch(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    final hasActiveFilters = _filters.isActive;

    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search movies...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _controller.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: _clear,
                              icon: const Icon(Icons.clear),
                            ),
                    ),
                    onChanged: _onQueryChanged,
                  ),
                ),
                const SizedBox(width: 8),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      tooltip: 'Filters',
                      onPressed: _openFilters,
                      icon: const Icon(Icons.tune),
                    ),
                    if (hasActiveFilters)
                      Positioned(
                        right: 8,
                        top: 8,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is UserScrollNotification) {
                  FocusScope.of(context).unfocus();
                }
                return false;
              },
              child: _buildBody(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (!_hasQuery && !_hasActiveFilters) {
      return const _IdleSearchView();
    }

    if (_isLoading && _items.isEmpty) {
      return const LoadingView();
    }

    if (_error != null && _items.isEmpty) {
      return ErrorView(
        message: friendlyErrorMessage(_error!),
        onRetry: _retry,
      );
    }

    if (_items.isEmpty) {
      if (_hasQuery && !_hasActiveFilters) {
        return EmptyView(
          icon: Icons.search_off,
          title: "No movies found for '$_query'",
          subtitle: 'Try a different search term.',
        );
      }
      return const EmptyView(
        icon: Icons.search_off,
        title: 'No movies match your filters.',
        subtitle: 'Try adjusting or resetting your filters.',
      );
    }

    return _SearchGrid(
      items: _items,
      isLoadingMore: _isLoadingMore,
      controller: _scrollController,
    );
  }
}

class _IdleSearchView extends StatelessWidget {
  const _IdleSearchView();

  @override
  Widget build(BuildContext context) {
    return const EmptyView(
      icon: Icons.search,
      title: 'Search for a movie',
      subtitle: 'Type at least 2 characters to start searching.',
    );
  }
}

class _SearchGrid extends StatelessWidget {
  const _SearchGrid({
    required this.items,
    required this.isLoadingMore,
    required this.controller,
  });

  final List<Movie> items;
  final bool isLoadingMore;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 700 ? 3 : 2;
    final itemCount = items.length + (isLoadingMore ? 1 : 0);

    return GridView.builder(
      controller: controller,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        childAspectRatio: 0.54,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (index >= items.length) {
          return const Center(child: CircularProgressIndicator());
        }
        final movie = items[index];
        return _SearchMovieTile(movie: movie);
      },
    );
  }
}

class _SearchMovieTile extends StatelessWidget {
  const _SearchMovieTile({required this.movie});

  final Movie movie;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => MovieDetailsScreen(movieId: movie.id),
          ),
        );
      },
      child: MovieCard(
        posterPath: movie.posterPath,
        title: movie.title,
        year: movie.releaseYear?.toString(),
        vote: movie.voteAverage,
      ),
    );
  }
}

// Bottom sheet for filters and sorting (same UI as before).
class _SearchFiltersSheet extends StatefulWidget {
  const _SearchFiltersSheet({required this.initial, required this.genres});

  final SearchFilters initial;
  final List<Genre> genres;

  @override
  State<_SearchFiltersSheet> createState() => _SearchFiltersSheetState();
}

class _SearchFiltersSheetState extends State<_SearchFiltersSheet> {
  late int? _genreId;
  late int? _year;
  late double _minRating;
  late SearchSortBy _sortBy;
  late bool _descending;

  @override
  void initState() {
    super.initState();
    _genreId = widget.initial.genreId;
    _year = widget.initial.year;
    _minRating = widget.initial.minRating;
    _sortBy = widget.initial.sortBy;
    _descending = widget.initial.descending;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentYear = DateTime.now().year;
    final years = List<int>.generate(60, (i) => currentYear - i);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: 16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Filters & sort', style: theme.textTheme.titleLarge),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _genreId = null;
                        _year = null;
                        _minRating = 0;
                        _sortBy = SearchSortBy.popularity;
                        _descending = true;
                      });
                    },
                    child: const Text('Reset'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text('Genre', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              DropdownButtonFormField<int?>(
                value: _genreId,
                isExpanded: true,
                decoration: const InputDecoration(border: OutlineInputBorder()),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Any'),
                  ),
                  for (final g in widget.genres)
                    DropdownMenuItem<int?>(
                      value: g.id,
                      child: Text(g.name),
                    ),
                ],
                onChanged: (value) => setState(() => _genreId = value),
              ),
              const SizedBox(height: 16),
              Text('Release year', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              DropdownButtonFormField<int?>(
                value: _year,
                isExpanded: true,
                decoration: const InputDecoration(border: OutlineInputBorder()),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Any'),
                  ),
                  for (final y in years)
                    DropdownMenuItem<int?>(
                      value: y,
                      child: Text('$y'),
                    ),
                ],
                onChanged: (value) => setState(() => _year = value),
              ),
              const SizedBox(height: 16),
              Text(
                _minRating == 0
                    ? 'Minimum rating: Any'
                    : 'Minimum rating: ${_minRating.toStringAsFixed(1)}+',
                style: theme.textTheme.titleSmall,
              ),
              Slider(
                value: _minRating,
                min: 0,
                max: 9,
                divisions: 18,
                label: _minRating == 0 ? 'Any' : _minRating.toStringAsFixed(1),
                onChanged: (value) => setState(() => _minRating = value),
              ),
              const SizedBox(height: 8),
              Text('Sort by', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Popularity'),
                    selected: _sortBy == SearchSortBy.popularity,
                    onSelected: (_) => setState(() => _sortBy = SearchSortBy.popularity),
                  ),
                  ChoiceChip(
                    label: const Text('Rating'),
                    selected: _sortBy == SearchSortBy.rating,
                    onSelected: (_) => setState(() => _sortBy = SearchSortBy.rating),
                  ),
                  ChoiceChip(
                    label: const Text('Release date'),
                    selected: _sortBy == SearchSortBy.releaseDate,
                    onSelected: (_) => setState(() => _sortBy = SearchSortBy.releaseDate),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text('Order', style: theme.textTheme.bodyMedium),
                  const SizedBox(width: 12),
                  ChoiceChip(
                    label: const Text('Descending'),
                    selected: _descending,
                    onSelected: (_) => setState(() => _descending = true),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Ascending'),
                    selected: !_descending,
                    onSelected: (_) => setState(() => _descending = false),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(context).pop(
                      SearchFilters(
                        genreId: _genreId,
                        year: _year,
                        minRating: _minRating,
                        sortBy: _sortBy,
                        descending: _descending,
                      ),
                    );
                  },
                  child: const Text('Apply'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

