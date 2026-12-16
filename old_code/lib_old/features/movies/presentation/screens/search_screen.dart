import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/core/widgets/empty_view.dart';
import 'package:cinelog/core/widgets/error_view.dart';
import 'package:cinelog/core/widgets/loading_view.dart';
import 'package:cinelog/core/widgets/movie_card.dart';
import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/movies/domain/search_filters.dart';
import 'package:cinelog/features/movies/presentation/controllers/search_controller.dart';
import 'package:cinelog/features/movies/presentation/providers/search_filter_providers.dart';
import 'package:cinelog/features/movies/presentation/widgets/search_filters_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Search screen for discovering movies from TMDB.
class SearchScreen extends ConsumerStatefulWidget {
  /// Creates a [SearchScreen].
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _controller;
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(searchQueryProvider));
    _scrollController = ScrollController()..addListener(_onScroll);
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 300) {
      ref.read(searchResultsProvider.notifier).loadMore();
    }
  }

  void _onQueryChanged(String value) {
    setState(() {}); // rebuild to show/hide clear button
    ref.read(searchQueryProvider.notifier).updateQuery(value);
  }

  void _clear() {
    _controller.clear();
    ref.read(searchQueryProvider.notifier).clear();
    setState(() {});
  }

  Future<void> _openFilters() async {
    final current = ref.read(searchFiltersProvider);
    final result = await showModalBottomSheet<dynamic>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SearchFiltersSheet(initial: current),
    );
    if (result is SearchFilters) {
      ref.read(searchFiltersProvider.notifier).setFilters(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(searchQueryProvider);
    final results = ref.watch(searchResultsProvider);
    final filters = ref.watch(searchFiltersProvider);
    final hasActiveFilters = filters.isActive;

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
              child: _buildBody(context, query, results),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    String query,
    AsyncValue<SearchResultsState> results,
  ) {
    final filters = ref.watch(searchFiltersProvider);
    final hasQuery = query.trim().length >= 2;
    final hasActiveFilters = filters.isActive;

    if (!hasQuery && !hasActiveFilters) {
      return const _IdleSearchView();
    }

    return results.when(
      loading: () => const LoadingView(),
      error: (error, _) => ErrorView(
        message: _errorMessage(error),
        onRetry: () => ref.read(searchResultsProvider.notifier).retry(),
      ),
      data: (data) {
        if (data.items.isEmpty) {
          if (hasQuery && !hasActiveFilters) {
            return EmptyView(
              icon: Icons.search_off,
              title: "No movies found for '$query'",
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
          items: data.items,
          isLoadingMore: data.isLoadingMore,
          controller: _scrollController,
        );
      },
    );
  }
}

String _errorMessage(Object error) {
  if (error is AppException) return error.message;
  return 'Something went wrong.';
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
      onTap: () => context.push('/movie/${movie.id}'),
      child: MovieCard(
        posterPath: movie.posterPath,
        title: movie.title,
        year: movie.releaseYear?.toString(),
        vote: movie.voteAverage,
      ),
    );
  }
}
