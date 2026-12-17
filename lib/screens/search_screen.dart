// Search screen for finding movies on TMDB.
// Supports debounce, pagination, and loading/empty/error states.
// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:cinelog/errors.dart';
import 'package:cinelog/models/movie.dart';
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
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  bool get _hasQuery => _query.trim().length >= 2;

  void _onQueryChanged(String value) {
    setState(() {}); // rebuild to show/hide clear button
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      final trimmed = value.trim();
      final nextQuery = trimmed.length < 2 ? '' : trimmed;
      if (nextQuery == _query) {
        // Even if same query, keep behavior consistent.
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

  void _triggerSearch({required bool reset}) {
    if (!_hasQuery) {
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
      final result = await _movieService.searchMovies(query, page: page);

      // Ignore outdated responses.
      if (token != _requestToken) return;
      if (query != _query) return;

      final items = result.items;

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

  Future<void> _loadMore() async {
    if (_isLoading || _isLoadingMore) return;
    if (_page >= _totalPages) return;
    if (!_hasQuery) return;

    final token = _requestToken;
    final query = _query;
    setState(() => _isLoadingMore = true);

    try {
      final result = await _movieService.searchMovies(query, page: _page + 1);
      if (token != _requestToken) return;
      if (query != _query) return;

      final items = result.items;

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
    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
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
    if (!_hasQuery) {
      return const _IdleSearchView();
    }

    if (_isLoading && _items.isEmpty) {
      return const LoadingView();
    }

    if (_error != null && _items.isEmpty) {
      return ErrorView(message: friendlyErrorMessage(_error!), onRetry: _retry);
    }

    if (_items.isEmpty) {
      return EmptyView(
        icon: Icons.search_off,
        title: "No movies found for '$_query'",
        subtitle: 'Try a different search term.',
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
        // Slightly taller than before to prevent overflow on large text sizes.
        childAspectRatio: 0.48,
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
