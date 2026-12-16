// Home screen showing TMDB movie sections (trending, now playing, popular, top rated).
// Each section loads on its own and has its own Retry button.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cinelog/constants.dart';
import 'package:cinelog/errors.dart';
import 'package:cinelog/models/genre.dart';
import 'package:cinelog/models/movie.dart';
import 'package:cinelog/screens/movie_details_screen.dart';
import 'package:cinelog/services/movie_service.dart';
import 'package:cinelog/theme.dart';
import 'package:cinelog/widgets/empty_view.dart';
import 'package:cinelog/widgets/error_view.dart';
import 'package:cinelog/widgets/loading_view.dart';
import 'package:cinelog/widgets/movie_card.dart';
import 'package:cinelog/widgets/scroll_arrows.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final MovieService _movieService = MovieService();

  List<Genre> _genres = const [];
  int? _selectedGenreId;

  bool _loadingTrending = true;
  bool _loadingNowPlaying = true;
  bool _loadingPopular = true;
  bool _loadingTopRated = true;

  Object? _trendingError;
  Object? _nowPlayingError;
  Object? _popularError;
  Object? _topRatedError;

  MoviePage? _trending;
  MoviePage? _nowPlaying;
  MoviePage? _popular;
  MoviePage? _topRated;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  // Loads all sections. Each one updates its own state when done.
  void _loadAll() {
    _loadGenres();
    _loadTrending();
    _loadNowPlaying();
    _loadPopular();
    _loadTopRated();
  }

  Future<void> _loadGenres() async {
    try {
      final genres = await _movieService.getGenres();
      if (!mounted) return;
      setState(() => _genres = genres);
    } catch (_) {
      // Genre chips are optional; the page still works without them.
    }
  }

  Future<void> _loadTrending() async {
    setState(() {
      _loadingTrending = true;
      _trendingError = null;
    });
    try {
      final page = await _movieService.getTrending();
      if (!mounted) return;
      setState(() {
        _trending = page;
        _loadingTrending = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _trendingError = e;
        _loadingTrending = false;
      });
    }
  }

  Future<void> _loadNowPlaying() async {
    setState(() {
      _loadingNowPlaying = true;
      _nowPlayingError = null;
    });
    try {
      final page = await _movieService.getNowPlaying();
      if (!mounted) return;
      setState(() {
        _nowPlaying = page;
        _loadingNowPlaying = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _nowPlayingError = e;
        _loadingNowPlaying = false;
      });
    }
  }

  Future<void> _loadPopular() async {
    setState(() {
      _loadingPopular = true;
      _popularError = null;
    });
    try {
      final page = await _movieService.getPopular();
      if (!mounted) return;
      setState(() {
        _popular = page;
        _loadingPopular = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _popularError = e;
        _loadingPopular = false;
      });
    }
  }

  Future<void> _loadTopRated() async {
    setState(() {
      _loadingTopRated = true;
      _topRatedError = null;
    });
    try {
      final page = await _movieService.getTopRated();
      if (!mounted) return;
      setState(() {
        _topRated = page;
        _loadingTopRated = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _topRatedError = e;
        _loadingTopRated = false;
      });
    }
  }

  Future<void> _onRefresh() async {
    _loadGenres();
    _loadNowPlaying();
    _loadPopular();
    _loadTopRated();
    // Wait for trending so the refresh indicator has meaningful feedback.
    await _loadTrending();
  }

  bool get _allSectionsEmptyForSelectedGenre {
    final genreId = _selectedGenreId;
    if (genreId == null) return false;

    final sections = [
      (loading: _loadingTrending, error: _trendingError, page: _trending),
      (loading: _loadingNowPlaying, error: _nowPlayingError, page: _nowPlaying),
      (loading: _loadingPopular, error: _popularError, page: _popular),
      (loading: _loadingTopRated, error: _topRatedError, page: _topRated),
    ];

    var anyLoading = false;
    var anyHasMatch = false;
    for (final section in sections) {
      if (section.loading) {
        anyLoading = true;
        continue;
      }
      if (section.error != null) {
        // Keep error sections visible; don't count as "all empty".
        anyHasMatch = true;
        continue;
      }
      final page = section.page;
      if (page == null) continue;
      final hasMatch = page.items.any((m) => m.genreIds.contains(genreId));
      if (hasMatch) {
        anyHasMatch = true;
      }
    }
    if (anyLoading) return false;
    return !anyHasMatch;
  }

  List<Movie> _filteredItems(MoviePage? page) {
    final items = page?.items ?? const <Movie>[];
    final genreId = _selectedGenreId;
    if (genreId == null) return items;
    return items.where((m) => m.genreIds.contains(genreId)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final showNoGenreResults = _allSectionsEmptyForSelectedGenre;

    return Scaffold(
      appBar: AppBar(title: const Text('CineLog')),
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              _HomeGenreChips(
                genres: _genres,
                selectedGenreId: _selectedGenreId,
                onSelected: (id) {
                  setState(() => _selectedGenreId = id);
                },
              ),
              const SizedBox(height: 8),
              if (showNoGenreResults)
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 24, 16, 0),
                  child: EmptyView(
                    icon: Icons.movie_filter_outlined,
                    title: 'No movies in this genre right now.',
                    subtitle: 'Try another genre or check back later.',
                  ),
                )
              else ...[
                _buildHeroBanner(),
                const SizedBox(height: 24),
                _buildSection(
                  title: 'Trending This Week',
                  isLoading: _loadingTrending,
                  error: _trendingError,
                  page: _trending,
                  onRetry: _loadTrending,
                ),
                const SizedBox(height: 20),
                _buildSection(
                  title: 'Now Playing',
                  isLoading: _loadingNowPlaying,
                  error: _nowPlayingError,
                  page: _nowPlaying,
                  onRetry: _loadNowPlaying,
                ),
                const SizedBox(height: 20),
                _buildSection(
                  title: 'Popular',
                  isLoading: _loadingPopular,
                  error: _popularError,
                  page: _popular,
                  onRetry: _loadPopular,
                ),
                const SizedBox(height: 20),
                _buildSection(
                  title: 'Top Rated',
                  isLoading: _loadingTopRated,
                  error: _topRatedError,
                  page: _topRated,
                  onRetry: _loadTopRated,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroBanner() {
    if (_loadingTrending) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: SizedBox(height: 220, child: Card(child: LoadingView())),
      );
    }
    if (_trendingError != null) {
      return const SizedBox.shrink();
    }
    final items = _filteredItems(_trending);
    if (items.isEmpty) return const SizedBox.shrink();
    final movie = items.first;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: _HeroBannerCard(movie: movie),
    );
  }

  Widget _buildSection({
    required String title,
    required bool isLoading,
    required Object? error,
    required MoviePage? page,
    required VoidCallback onRetry,
  }) {
    // When filtering by genre, hide sections that have data but no matches.
    final genreId = _selectedGenreId;
    if (genreId != null && !isLoading && error == null && page != null) {
      final hasMatch = page.items.any((m) => m.genreIds.contains(genreId));
      if (!hasMatch) return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(title: title),
          const SizedBox(height: 12),
          SizedBox(
            height: 360,
            child: _buildSectionBody(
              isLoading: isLoading,
              error: error,
              page: page,
              onRetry: onRetry,
              filteredByGenre: genreId != null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionBody({
    required bool isLoading,
    required Object? error,
    required MoviePage? page,
    required VoidCallback onRetry,
    required bool filteredByGenre,
  }) {
    if (isLoading) return const LoadingView();
    if (error != null) {
      return ErrorView(message: friendlyErrorMessage(error), onRetry: onRetry);
    }
    final items = _filteredItems(page);
    if (items.isEmpty) {
      if (filteredByGenre) {
        return const SizedBox.shrink();
      }
      return const EmptyView(
        icon: Icons.movie_outlined,
        title: 'No movies found',
        subtitle: 'Check back later for new titles.',
      );
    }
    return _HorizontalMovieList(items: items);
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const Spacer(),
      ],
    );
  }
}

class _HorizontalMovieList extends StatefulWidget {
  const _HorizontalMovieList({required this.items});

  final List<Movie> items;

  @override
  State<_HorizontalMovieList> createState() => _HorizontalMovieListState();
}

class _HorizontalMovieListState extends State<_HorizontalMovieList> {
  late final ScrollController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = ListView.separated(
      controller: _controller,
      scrollDirection: Axis.horizontal,
      itemCount: widget.items.length,
      separatorBuilder: (_, _) => const SizedBox(width: 12),
      itemBuilder: (context, index) {
        final movie = widget.items[index];
        return SizedBox(
          width: 150,
          child: InkWell(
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
          ),
        );
      },
    );

    // Wrap with arrows for button scrolling (swipe still works).
    return ScrollArrows(controller: _controller, child: list);
  }
}

class _HeroBannerCard extends StatelessWidget {
  const _HeroBannerCard({required this.movie});

  final Movie movie;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final backdropPath = movie.backdropPath ?? movie.posterPath;
    final imageUrl = backdropPath == null
        ? null
        : '${Constants.tmdbImageBaseUrl}${Constants.imageSizeW780}$backdropPath';

    return Semantics(
      button: true,
      label: 'Open ${movie.title} details',
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => MovieDetailsScreen(movieId: movie.id),
            ),
          );
        },
        child: Ink(
          height: 220,
          decoration: BoxDecoration(
            color: kCineLogSurface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (imageUrl != null)
                  CachedNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.cover,
                    placeholder: (context, _) => Container(
                      color: kCineLogSurface,
                      alignment: Alignment.center,
                      child: const CircularProgressIndicator(),
                    ),
                    errorWidget: (context, _, _) => const _BackdropFallback(),
                  )
                else
                  const _BackdropFallback(),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.1),
                        Colors.black.withValues(alpha: 0.75),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Featured',
                        style: textTheme.labelLarge?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        movie.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.star, color: kCineLogGold, size: 20),
                          const SizedBox(width: 4),
                          Text(
                            movie.voteAverage.toStringAsFixed(1),
                            style: textTheme.bodyMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (movie.releaseYear != null) ...[
                            const SizedBox(width: 12),
                            Text(
                              movie.releaseYear.toString(),
                              style: textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BackdropFallback extends StatelessWidget {
  const _BackdropFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: kCineLogSurface,
      alignment: Alignment.center,
      child: Icon(Icons.movie, size: 64, color: Theme.of(context).hintColor),
    );
  }
}

// Genre filter chips shown at the top of the Home screen.
class _HomeGenreChips extends StatefulWidget {
  const _HomeGenreChips({
    required this.genres,
    required this.selectedGenreId,
    required this.onSelected,
  });

  final List<Genre> genres;
  final int? selectedGenreId;
  final ValueChanged<int?> onSelected;

  @override
  State<_HomeGenreChips> createState() => _HomeGenreChipsState();
}

class _HomeGenreChipsState extends State<_HomeGenreChips> {
  late final ScrollController _controller;
  bool _canScrollLeft = false;
  bool _canScrollRight = false;
  int _lastItemCount = -1;

  static const Duration _scrollDuration = Duration(milliseconds: 300);
  static const Curve _scrollCurve = Curves.easeInOut;

  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
    _controller.addListener(_updateArrows);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateArrows());
  }

  @override
  void didUpdateWidget(covariant _HomeGenreChips oldWidget) {
    super.didUpdateWidget(oldWidget);
    final itemCount = widget.genres.length + 1;
    if (_lastItemCount != itemCount) {
      _lastItemCount = itemCount;
      WidgetsBinding.instance.addPostFrameCallback((_) => _updateArrows());
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_updateArrows);
    _controller.dispose();
    super.dispose();
  }

  void _updateArrows() {
    if (!_controller.hasClients) {
      _setArrows(canScrollLeft: false, canScrollRight: false);
      return;
    }
    final position = _controller.position;
    final max = position.maxScrollExtent;
    final offset = position.pixels;
    final canScrollLeft = offset > 0.5;
    final canScrollRight = offset < max - 0.5;
    _setArrows(canScrollLeft: canScrollLeft, canScrollRight: canScrollRight);
  }

  void _setArrows({required bool canScrollLeft, required bool canScrollRight}) {
    if (!mounted) return;
    if (_canScrollLeft == canScrollLeft && _canScrollRight == canScrollRight) {
      return;
    }
    setState(() {
      _canScrollLeft = canScrollLeft;
      _canScrollRight = canScrollRight;
    });
  }

  void _scrollBy(double delta) {
    if (!_controller.hasClients) return;
    final position = _controller.position;
    final target = (position.pixels + delta).clamp(
      0.0,
      position.maxScrollExtent,
    );
    _controller.animateTo(
      target,
      duration: _scrollDuration,
      curve: _scrollCurve,
    );
  }

  double _scrollStep(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width * 0.6;
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return SizedBox(
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ListView.separated(
            controller: _controller,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: widget.genres.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              if (index == 0) {
                final isSelected = widget.selectedGenreId == null;
                return ChoiceChip(
                  label: const Text('All'),
                  selected: isSelected,
                  onSelected: (_) => widget.onSelected(null),
                );
              }
              final genre = widget.genres[index - 1];
              final isSelected = widget.selectedGenreId == genre.id;
              return ChoiceChip(
                label: Text(genre.name),
                selected: isSelected,
                onSelected: (_) => widget.onSelected(genre.id),
              );
            },
          ),
          if (_canScrollLeft)
            Positioned(
              left: 0,
              child: _ChipArrowButton(
                icon: isRtl ? Icons.chevron_right : Icons.chevron_left,
                tooltip: 'Scroll left',
                onPressed: () => _scrollBy(-_scrollStep(context)),
              ),
            ),
          if (_canScrollRight)
            Positioned(
              right: 0,
              child: _ChipArrowButton(
                icon: isRtl ? Icons.chevron_left : Icons.chevron_right,
                tooltip: 'Scroll right',
                onPressed: () => _scrollBy(_scrollStep(context)),
              ),
            ),
        ],
      ),
    );
  }
}

class _ChipArrowButton extends StatelessWidget {
  const _ChipArrowButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = (isDark ? Colors.black : Colors.white).withValues(
      alpha: 0.72,
    );
    final fgColor = isDark ? Colors.white : Colors.black87;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Material(
        color: bgColor,
        shape: const CircleBorder(),
        elevation: 2,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 32,
            height: 32,
            child: Icon(icon, size: 18, color: fgColor, semanticLabel: tooltip),
          ),
        ),
      ),
    );
  }
}
