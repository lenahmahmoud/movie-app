// Home screen showing TMDB movie sections (trending, now playing, popular, top rated).
// Each section loads on its own and has its own Retry button.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cinelog/constants.dart';
import 'package:cinelog/errors.dart';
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
    _loadTrending();
    _loadNowPlaying();
    _loadPopular();
    _loadTopRated();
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
    _loadNowPlaying();
    _loadPopular();
    _loadTopRated();
    // Wait for trending so the refresh indicator has meaningful feedback.
    await _loadTrending();
  }

  @override
  Widget build(BuildContext context) {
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
    final items = _trending?.items ?? const <Movie>[];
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
  }) {
    if (isLoading) return const LoadingView();
    if (error != null) {
      return ErrorView(message: friendlyErrorMessage(error), onRetry: onRetry);
    }
    final items = page?.items ?? const <Movie>[];
    if (items.isEmpty) {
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
