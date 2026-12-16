import 'package:cached_network_image/cached_network_image.dart';
import 'package:cinelog/core/constants.dart';
import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/core/theme/app_theme.dart';
import 'package:cinelog/core/widgets/error_view.dart';
import 'package:cinelog/core/widgets/loading_view.dart';
import 'package:cinelog/core/widgets/rating_stars.dart';
import 'package:cinelog/features/movies/domain/cast_member.dart';
import 'package:cinelog/features/movies/domain/movie_details.dart';
import 'package:cinelog/features/movies/presentation/providers/movie_providers.dart';
import 'package:cinelog/features/movies/presentation/widgets/where_to_watch_section.dart';
import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/reviews/presentation/providers/review_providers.dart';
import 'package:cinelog/features/reviews/presentation/widgets/review_card.dart';
import 'package:cinelog/features/watchlist/domain/watchlist_item.dart';
import 'package:cinelog/features/watchlist/presentation/providers/watchlist_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

/// Movie details screen showing real TMDB data.
class MovieDetailsScreen extends ConsumerWidget {
  /// Creates a [MovieDetailsScreen].
  const MovieDetailsScreen({super.key, required this.movieId});

  /// TMDB movie id.
  final int movieId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(movieDetailsProvider(movieId));
    return async.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Movie details')),
        body: const LoadingView(),
      ),
      error: (error, _) {
        if (error is NotFoundException) {
          return const _MovieNotFoundScreen();
        }
        return Scaffold(
          appBar: AppBar(title: const Text('Movie details')),
          body: ErrorView(
            message: error is AppException
                ? error.message
                : 'Something went wrong.',
            onRetry: () => ref.invalidate(movieDetailsProvider(movieId)),
          ),
        );
      },
      data: (movie) => _MovieDetailsBody(movie: movie),
    );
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
                onPressed: () => context.pop(),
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
                  _TrailerSection(movie: movie),
                  const SizedBox(height: 24),
                  _CommunitySection(movie: movie),
                  const SizedBox(height: 16),
                  WhereToWatchSection(movieId: movie.id),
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
        onPressed: () => context.pop(),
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
            height: 170,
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

class _TrailerSection extends StatelessWidget {
  const _TrailerSection({required this.movie});
  final MovieDetails movie;

  @override
  Widget build(BuildContext context) {
    final key = movie.trailerKey;
    if (key == null || key.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () => _openTrailer(context, key),
        icon: const Icon(Icons.play_arrow),
        label: const Text('Watch trailer'),
      ),
    );
  }

  Future<void> _openTrailer(BuildContext context, String key) async {
    final uri = Uri.parse('https://www.youtube.com/watch?v=$key');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the trailer.')),
      );
    }
  }
}

class _CommunitySection extends ConsumerWidget {
  const _CommunitySection({required this.movie});
  final MovieDetails movie;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final summaryAsync = ref.watch(ratingSummaryProvider(movie.id));
    final reviewsAsync = ref.watch(movieReviewsProvider(movie.id));
    final myReviewAsync = ref.watch(myReviewProvider(movie.id));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Community', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        summaryAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: LinearProgressIndicator(),
          ),
          error: (e, _) => Row(
            children: [
              Expanded(
                child: Text(
                  e is AppException ? e.message : 'Something went wrong.',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              TextButton(
                onPressed: () =>
                    ref.invalidate(ratingSummaryProvider(movie.id)),
                child: const Text('Retry'),
              ),
            ],
          ),
          data: (summary) {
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
        reviewsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: LinearProgressIndicator(),
          ),
          error: (e, _) => Row(
            children: [
              Expanded(
                child: Text(
                  e is AppException ? e.message : 'Could not load reviews.',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              TextButton(
                onPressed: () => ref.invalidate(movieReviewsProvider(movie.id)),
                child: const Text('Retry'),
              ),
            ],
          ),
          data: (reviews) {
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
                onPressed: () => context.push('/movie/${movie.id}/reviews'),
                child: const Text('See all reviews'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: () => context.push('/movie/${movie.id}/review'),
                child: myReviewAsync.when(
                  data: (mine) => Text(
                    mine == null ? 'Write a review' : 'Edit your review',
                  ),
                  loading: () => const Text('Write a review'),
                  error: (_, _) => const Text('Write a review'),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _WatchlistActionArea extends ConsumerWidget {
  const _WatchlistActionArea({required this.movie});
  final MovieDetails movie;

  Movie get _asMovie => Movie(
    id: movie.id,
    title: movie.title,
    posterPath: movie.posterPath,
    backdropPath: movie.backdropPath,
    overview: movie.overview,
    releaseDate: movie.releaseDate,
    voteAverage: movie.voteAverage,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemAsync = ref.watch(watchlistItemProvider(movie.id));
    final actionState = ref.watch(watchlistActionsProvider);
    final isLoading = actionState.isLoading;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Watchlist', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        itemAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: LinearProgressIndicator(),
          ),
          error: (e, _) => Text(
            e is AppException ? e.message : 'Something went wrong.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          data: (item) {
            if (item == null) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ElevatedButton.icon(
                    key: const Key('watchlist-add'),
                    onPressed: isLoading ? null : () => _add(context, ref),
                    icon: isLoading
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
                    onPressed:
                        isLoading ? null : () => _markWatched(context, ref),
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
                      onPressed: isLoading
                          ? null
                          : () => _markWatched(context, ref),
                      icon: isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_circle_outline),
                      label: const Text('Mark as watched'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    key: const Key('watchlist-remove'),
                    onPressed: isLoading
                        ? null
                        : () => _remove(context, ref, item),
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
                    onPressed: isLoading
                        ? null
                        : () => _setPlanned(context, ref),
                    icon: isLoading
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
                  onPressed: isLoading
                      ? null
                      : () => _remove(context, ref, item),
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

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    await ref.read(watchlistActionsProvider.notifier).add(_asMovie);
    if (!context.mounted) return;
    _showResult(context, ref, success: 'Added to watchlist');
  }

  Future<void> _markWatched(BuildContext context, WidgetRef ref) async {
    await ref.read(watchlistActionsProvider.notifier).markAsWatched(_asMovie);
    if (!context.mounted) return;
    _showResult(context, ref, success: 'Marked as watched');
  }

  Future<void> _setPlanned(BuildContext context, WidgetRef ref) async {
    await ref.read(watchlistActionsProvider.notifier).setPlanned(movie.id);
    if (!context.mounted) return;
    _showResult(context, ref, success: 'Moved to planned');
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    WatchlistItem item,
  ) async {
    final original = item;
    await ref.read(watchlistActionsProvider.notifier).remove(movie.id);
    if (!context.mounted) return;
    final state = ref.read(watchlistActionsProvider);
    if (state.hasError) {
      _showResult(context, ref, success: '');
      return;
    }
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Removed from watchlist'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            ref.read(watchlistActionsProvider.notifier).restore(original);
          },
        ),
      ),
    );
  }

  void _showResult(
    BuildContext context,
    WidgetRef ref, {
    required String success,
  }) {
    final state = ref.read(watchlistActionsProvider);
    if (!context.mounted) return;
    if (state.hasError) {
      final err = state.error;
      final msg = err is StateError && err.message == 'Not signed in'
          ? 'Please sign in to use your watchlist.'
          : err is AppException
              ? err.message
              : 'Something went wrong.';
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      return;
    }
    if (success.isNotEmpty) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(success)));
    }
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
