// Movie details screen: shows full movie info from TMDB.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cinelog/constants.dart';
import 'package:cinelog/errors.dart';
import 'package:cinelog/models/movie.dart';
import 'package:cinelog/models/movie_details.dart';
import 'package:cinelog/models/review.dart';
import 'package:cinelog/models/watchlist_item.dart';
import 'package:cinelog/screens/movie_reviews_screen.dart';
import 'package:cinelog/screens/write_review_screen.dart';
import 'package:cinelog/services/movie_service.dart';
import 'package:cinelog/services/review_service.dart';
import 'package:cinelog/services/watchlist_service.dart';
import 'package:cinelog/theme.dart';
import 'package:cinelog/widgets/error_view.dart';
import 'package:cinelog/widgets/loading_view.dart';
import 'package:cinelog/widgets/rating_stars.dart';
import 'package:cinelog/widgets/review_card.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

class MovieDetailsScreen extends StatefulWidget {
  const MovieDetailsScreen({super.key, required this.movieId});

  final int movieId;

  @override
  State<MovieDetailsScreen> createState() => _MovieDetailsScreenState();
}

class _MovieDetailsScreenState extends State<MovieDetailsScreen> {
  final MovieService _movieService = MovieService();
  bool _isLoading = true;
  Object? _error;
  MovieDetails? _movie;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final movie = await _movieService.getMovieDetails(widget.movieId);
      if (!mounted) return;
      setState(() {
        _movie = movie;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Movie details')),
        body: const LoadingView(),
      );
    }

    if (_error != null) {
      if (isNotFoundError(_error!)) {
        return const _MovieNotFoundScreen();
      }
      return Scaffold(
        appBar: AppBar(title: const Text('Movie details')),
        body: ErrorView(message: friendlyErrorMessage(_error!), onRetry: _load),
      );
    }

    return _MovieDetailsBody(movie: _movie!);
  }
}

class _MovieNotFoundScreen extends StatelessWidget {
  const _MovieNotFoundScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Movie not found')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.movie_filter_outlined,
                size: 64,
                color: Theme.of(context).hintColor,
              ),
              const SizedBox(height: 16),
              Text(
                'Movie not found',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'The movie you are looking for could not be found.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: Theme.of(context).hintColor),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Back'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MovieDetailsBody extends StatefulWidget {
  const _MovieDetailsBody({required this.movie});
  final MovieDetails movie;

  @override
  State<_MovieDetailsBody> createState() => _MovieDetailsBodyState();
}

class _MovieDetailsBodyState extends State<_MovieDetailsBody> {
  bool _overviewExpanded = false;

  @override
  Widget build(BuildContext context) {
    final movie = widget.movie;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _BackdropAppBar(movie: movie),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _MainInfo(movie: movie),
                  const SizedBox(height: 20),
                  _OverviewSection(
                    overview: movie.overview,
                    expanded: _overviewExpanded,
                    onToggle: () =>
                        setState(() => _overviewExpanded = !_overviewExpanded),
                  ),
                  const SizedBox(height: 24),
                  _CastSection(cast: movie.cast),
                  const SizedBox(height: 24),
                  _CommunitySection(movie: movie),
                  const SizedBox(height: 16),
                  _WatchlistActionArea(movie: movie),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BackdropAppBar extends StatelessWidget {
  const _BackdropAppBar({required this.movie});
  final MovieDetails movie;

  @override
  Widget build(BuildContext context) {
    final backdrop = movie.backdropPath ?? movie.posterPath;
    final imageUrl = backdrop == null
        ? null
        : '${Constants.tmdbImageBaseUrl}${Constants.imageSizeW780}$backdrop';
    return SliverAppBar(
      pinned: true,
      expandedHeight: 280,
      leading: IconButton(
        tooltip: 'Back',
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.arrow_back),
      ),
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsetsDirectional.fromSTEB(56, 0, 16, 16),
        title: Text(
          movie.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        background: Stack(
          fit: StackFit.expand,
          children: [
            if (imageUrl != null)
              CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                placeholder: (_, _) => Container(color: kCineLogSurface),
                errorWidget: (_, _, _) => _backdropFallback(context),
              )
            else
              _backdropFallback(context),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.2),
                    Colors.black.withValues(alpha: 0.75),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 16,
              bottom: 56,
              child: Row(
                children: [
                  const Icon(Icons.star, color: kCineLogGold, size: 20),
                  const SizedBox(width: 4),
                  Text(
                    movie.voteAverage.toStringAsFixed(1),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _backdropFallback(BuildContext context) {
    return Container(
      color: kCineLogSurface,
      alignment: Alignment.center,
      child: Icon(Icons.movie, size: 72, color: Theme.of(context).hintColor),
    );
  }
}

class _MainInfo extends StatelessWidget {
  const _MainInfo({required this.movie});
  final MovieDetails movie;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final year = movie.releaseYear?.toString();
    final runtime = formatRuntime(movie.runtime);
    final metaParts = <String>[?year, ?runtime];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: _Poster(path: movie.posterPath),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                movie.title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (metaParts.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  metaParts.join(' • '),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  RatingStars(rating: (movie.voteAverage / 2).clamp(0.0, 5.0)),
                  const SizedBox(width: 8),
                  Text(
                    movie.voteAverage.toStringAsFixed(1),
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${movie.voteCount} votes',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).hintColor,
                ),
              ),
              if (movie.tagline.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  movie.tagline,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).hintColor,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
              if (movie.genres.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: movie.genres
                      .map((g) => Chip(label: Text(g)))
                      .toList(),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Poster extends StatelessWidget {
  const _Poster({required this.path});
  final String? path;

  @override
  Widget build(BuildContext context) {
    if (path == null || path!.isEmpty) {
      return AspectRatio(
        aspectRatio: 2 / 3,
        child: Container(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          alignment: Alignment.center,
          child: Icon(
            Icons.movie,
            color: Theme.of(context).hintColor,
            size: 40,
          ),
        ),
      );
    }
    final url = '${Constants.tmdbImageBaseUrl}${Constants.imageSizeW500}$path';
    return AspectRatio(
      aspectRatio: 2 / 3,
      child: CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        placeholder: (_, _) => Container(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
        ),
        errorWidget: (_, _, _) => Container(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          alignment: Alignment.center,
          child: Icon(
            Icons.movie,
            color: Theme.of(context).hintColor,
            size: 40,
          ),
        ),
      ),
    );
  }
}

class _OverviewSection extends StatelessWidget {
  const _OverviewSection({
    required this.overview,
    required this.expanded,
    required this.onToggle,
  });
  final String overview;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = overview.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Overview', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        if (text.isEmpty)
          Text(
            'No overview available.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).hintColor,
            ),
          )
        else ...[
          Text(
            text,
            style: theme.textTheme.bodyMedium,
            maxLines: expanded ? null : 4,
            overflow: expanded ? TextOverflow.visible : TextOverflow.ellipsis,
          ),
          if (text.length > 160)
            TextButton(
              onPressed: onToggle,
              child: Text(expanded ? 'Read less' : 'Read more'),
            ),
        ],
      ],
    );
  }
}

class _CastSection extends StatelessWidget {
  const _CastSection({required this.cast});
  final List<CastMember> cast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Cast', style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        if (cast.isEmpty)
          Text(
            'No cast information available.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).hintColor,
            ),
          )
        else
          SizedBox(
            height: 190,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: cast.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) => _CastCard(member: cast[index]),
            ),
          ),
      ],
    );
  }
}

class _CastCard extends StatelessWidget {
  const _CastCard({required this.member});
  final CastMember member;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 96,
      child: Column(
        children: [
          _CastAvatar(path: member.profilePath, name: member.name),
          const SizedBox(height: 8),
          Text(
            member.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            member.character,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: Theme.of(context).hintColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _CastAvatar extends StatelessWidget {
  const _CastAvatar({required this.path, required this.name});
  final String? path;
  final String name;

  @override
  Widget build(BuildContext context) {
    final initials = _initials(name);
    final imageUrl = (path == null || path!.isEmpty)
        ? null
        : '${Constants.tmdbImageBaseUrl}${Constants.imageSizeW185}$path';
    return CircleAvatar(
      radius: 36,
      backgroundColor: kCineLogSurface,
      child: ClipOval(
        child: SizedBox(
          width: 72,
          height: 72,
          child: imageUrl == null
              ? _Initials(initials: initials)
              : CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.cover,
                  placeholder: (_, _) => _Initials(initials: initials),
                  errorWidget: (_, _, _) => _Initials(initials: initials),
                ),
        ),
      ),
    );
  }
}

class _Initials extends StatelessWidget {
  const _Initials({required this.initials});
  final String initials;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: kCineLogSurface,
      alignment: Alignment.center,
      child: Text(
        initials,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(color: kCineLogPrimaryText),
      ),
    );
  }
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
      .toUpperCase();
}

// Community reviews block: summary + preview + buttons.
class _CommunitySection extends StatefulWidget {
  const _CommunitySection({required this.movie});
  final MovieDetails movie;

  @override
  State<_CommunitySection> createState() => _CommunitySectionState();
}

class _CommunitySectionState extends State<_CommunitySection> {
  final ReviewService _reviewService = ReviewService();
  late Future<RatingSummary> _summaryFuture;

  @override
  void initState() {
    super.initState();
    _summaryFuture = _reviewService.getSummary(widget.movie.id);
  }

  void _reloadSummary() {
    setState(() {
      _summaryFuture = _reviewService.getSummary(widget.movie.id);
    });
  }

  Future<void> _openWriteReview() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => WriteReviewScreen(movie: _asMovie())),
    );
    _reloadSummary();
  }

  Future<void> _openAllReviews() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => MovieReviewsScreen(movie: _asMovie())),
    );
    _reloadSummary();
  }

  Movie _asMovie() {
    final m = widget.movie;
    return Movie(
      id: m.id,
      title: m.title,
      posterPath: m.posterPath,
      backdropPath: m.backdropPath,
      overview: m.overview,
      releaseDate: m.releaseDate,
      voteAverage: m.voteAverage,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Community', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        FutureBuilder<RatingSummary>(
          future: _summaryFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: LinearProgressIndicator(),
              );
            }
            if (snapshot.hasError) {
              return Row(
                children: [
                  Expanded(
                    child: Text(
                      friendlyErrorMessage(snapshot.error!),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  TextButton(
                    onPressed: _reloadSummary,
                    child: const Text('Retry'),
                  ),
                ],
              );
            }
            final summary = snapshot.data ?? RatingSummary.empty;
            if (summary.count == 0) {
              return Text(
                'No reviews yet',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.hintColor,
                ),
              );
            }
            return Row(
              children: [
                RatingStars(rating: summary.average ?? 0),
                const SizedBox(width: 8),
                Text(
                  '${(summary.average ?? 0).toStringAsFixed(1)} • ${summary.count} ${summary.count == 1 ? 'review' : 'reviews'}',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        StreamBuilder<List<Review>>(
          stream: _reviewService.watchForMovie(widget.movie.id),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: LinearProgressIndicator(),
              );
            }
            if (snapshot.hasError) {
              return Row(
                children: [
                  Expanded(
                    child: Text(
                      friendlyErrorMessage(snapshot.error!),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() {}),
                    child: const Text('Retry'),
                  ),
                ],
              );
            }
            final reviews = snapshot.data ?? const <Review>[];
            final preview = reviews.take(3).toList();
            if (preview.isEmpty) return const SizedBox.shrink();
            return Column(
              children: [
                for (final review in preview)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ReviewCard(review: review, isOwn: false),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _openAllReviews,
                child: const Text('See all reviews'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: uid == null
                  ? FilledButton(
                      onPressed: _openWriteReview,
                      child: const Text('Write a review'),
                    )
                  : StreamBuilder<Review?>(
                      stream: _reviewService.watchMine(uid, widget.movie.id),
                      builder: (context, snapshot) {
                        final mine = snapshot.data;
                        final label = mine == null
                            ? 'Write a review'
                            : 'Edit your review';
                        return FilledButton(
                          onPressed: _openWriteReview,
                          child: Text(label),
                        );
                      },
                    ),
            ),
          ],
        ),
      ],
    );
  }
}

// Watchlist action buttons for the details screen.
class _WatchlistActionArea extends StatefulWidget {
  const _WatchlistActionArea({required this.movie});
  final MovieDetails movie;

  @override
  State<_WatchlistActionArea> createState() => _WatchlistActionAreaState();
}

class _WatchlistActionAreaState extends State<_WatchlistActionArea> {
  final WatchlistService _watchlistService = WatchlistService();
  bool _isBusy = false;

  Movie get _asMovie => Movie(
    id: widget.movie.id,
    title: widget.movie.title,
    posterPath: widget.movie.posterPath,
    backdropPath: widget.movie.backdropPath,
    overview: widget.movie.overview,
    releaseDate: widget.movie.releaseDate,
    voteAverage: widget.movie.voteAverage,
  );

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _showError(Object error) {
    if (!mounted) return;
    final message = friendlyErrorMessage(error);
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _runAction(Future<void> Function(String uid) action) async {
    if (_isBusy) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _showMessage('Please sign in to use your watchlist.');
      return;
    }
    setState(() => _isBusy = true);
    try {
      await action(uid);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _add() async {
    await _runAction((uid) async {
      await _watchlistService.addToWatchlist(uid, _asMovie);
      _showMessage('Added to watchlist');
    });
  }

  Future<void> _markAsWatched() async {
    await _runAction((uid) async {
      await _watchlistService.markAsWatched(uid, _asMovie);
      _showMessage('Marked as watched');
    });
  }

  Future<void> _setPlanned() async {
    await _runAction((uid) async {
      await _watchlistService.setStatus(
        uid,
        widget.movie.id,
        WatchStatus.planned,
      );
      _showMessage('Moved to planned');
    });
  }

  Future<void> _remove(WatchlistItem item) async {
    if (_isBusy) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _showMessage('Please sign in to use your watchlist.');
      return;
    }
    setState(() => _isBusy = true);
    try {
      await _watchlistService.remove(uid, widget.movie.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Removed from watchlist'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              _watchlistService.restore(uid, item);
            },
          ),
        ),
      );
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Watchlist', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (uid == null)
          ElevatedButton.icon(
            key: const Key('watchlist-add'),
            onPressed: _isBusy
                ? null
                : () => _showMessage('Please sign in to use your watchlist.'),
            icon: const Icon(Icons.bookmark_add_outlined),
            label: const Text('Add to watchlist'),
          )
        else
          StreamBuilder<WatchlistItem?>(
            stream: _watchlistService.watchItem(uid, widget.movie.id),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator(),
                );
              }
              if (snapshot.hasError) {
                return Text(
                  friendlyErrorMessage(snapshot.error!),
                  style: Theme.of(context).textTheme.bodyMedium,
                );
              }

              final item = snapshot.data;
              if (item == null) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ElevatedButton.icon(
                      key: const Key('watchlist-add'),
                      onPressed: _isBusy ? null : _add,
                      icon: _isBusy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.bookmark_add_outlined),
                      label: const Text('Add to watchlist'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      key: const Key('watchlist-mark-watched'),
                      onPressed: _isBusy ? null : _markAsWatched,
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Mark as watched'),
                    ),
                  ],
                );
              }

              if (item.status == WatchStatus.planned) {
                return Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        key: const Key('watchlist-mark-watched'),
                        onPressed: _isBusy ? null : _markAsWatched,
                        icon: _isBusy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.check_circle_outline),
                        label: const Text('Mark as watched'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      key: const Key('watchlist-remove'),
                      onPressed: _isBusy ? null : () => _remove(item),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Remove'),
                    ),
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      key: const Key('watchlist-watched'),
                      onPressed: _isBusy ? null : _setPlanned,
                      icon: _isBusy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_circle),
                      label: const Text('Watched'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    key: const Key('watchlist-remove-watched'),
                    onPressed: _isBusy ? null : () => _remove(item),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Remove'),
                  ),
                ],
              );
            },
          ),
      ],
    );
  }
}

/// Formats a runtime in minutes to a human-readable string.
String? formatRuntime(int? minutes) {
  if (minutes == null || minutes <= 0) return null;
  final hours = minutes ~/ 60;
  final mins = minutes % 60;
  if (hours == 0) return '${mins}m';
  if (mins == 0) return '${hours}h';
  return '${hours}h ${mins}m';
}

