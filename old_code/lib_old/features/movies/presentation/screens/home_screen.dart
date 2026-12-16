import 'package:cached_network_image/cached_network_image.dart';
import 'package:cinelog/core/constants.dart';
import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/core/theme/app_theme.dart';
import 'package:cinelog/core/widgets/empty_view.dart';
import 'package:cinelog/core/widgets/error_view.dart';
import 'package:cinelog/core/widgets/loading_view.dart';
import 'package:cinelog/core/widgets/movie_card.dart';
import 'package:cinelog/core/widgets/section_header.dart';
import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/movies/domain/movie_page.dart';
import 'package:cinelog/features/movies/presentation/providers/genre_providers.dart';
import 'package:cinelog/features/movies/presentation/providers/movie_providers.dart';
import 'package:cinelog/features/movies/presentation/widgets/home_genre_chips.dart';
import 'package:cinelog/features/movies/presentation/widgets/horizontal_movie_list.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Home screen showing real TMDB movie discovery sections.
class HomeScreen extends ConsumerWidget {
  /// Creates a [HomeScreen].
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedGenreId = ref.watch(selectedHomeGenreProvider);
    final showNoGenreResults = selectedGenreId != null &&
        _allSectionsEmptyForGenre(ref, selectedGenreId);

    return Scaffold(
      appBar: AppBar(title: const Text('CineLog')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(trendingProvider);
          ref.invalidate(nowPlayingProvider);
          ref.invalidate(popularProvider);
          ref.invalidate(topRatedProvider);
          ref.invalidate(movieGenresProvider);
          // Wait for the trending provider to settle so the indicator has
          // meaningful feedback; other sections refresh independently.
          try {
            await ref.read(trendingProvider.future);
          } catch (_) {
            // Ignore: individual sections show their own error states.
          }
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              const HomeGenreChips(),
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
                _HeroBanner(selectedGenreId: selectedGenreId),
                const SizedBox(height: 24),
                _MovieSection(
                  title: 'Trending This Week',
                  provider: trendingProvider,
                  onRetry: () => ref.invalidate(trendingProvider),
                  selectedGenreId: selectedGenreId,
                ),
                const SizedBox(height: 20),
                _MovieSection(
                  title: 'Now Playing',
                  provider: nowPlayingProvider,
                  onRetry: () => ref.invalidate(nowPlayingProvider),
                  selectedGenreId: selectedGenreId,
                ),
                const SizedBox(height: 20),
                _MovieSection(
                  title: 'Popular',
                  provider: popularProvider,
                  onRetry: () => ref.invalidate(popularProvider),
                  selectedGenreId: selectedGenreId,
                ),
                const SizedBox(height: 20),
                _MovieSection(
                  title: 'Top Rated',
                  provider: topRatedProvider,
                  onRetry: () => ref.invalidate(topRatedProvider),
                  selectedGenreId: selectedGenreId,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  bool _allSectionsEmptyForGenre(WidgetRef ref, int genreId) {
    final providers = [
      trendingProvider,
      nowPlayingProvider,
      popularProvider,
      topRatedProvider,
    ];
    var anyLoading = false;
    var anyHasMatch = false;
    for (final provider in providers) {
      final value = ref.watch(provider);
      if (value.isLoading) {
        anyLoading = true;
        continue;
      }
      if (value.hasError) {
        // Keep error sections visible; don't count as "all empty".
        anyHasMatch = true;
        continue;
      }
      final page = value.value;
      if (page == null) continue;
      final hasMatch = page.items.any((m) => m.genreIds.contains(genreId));
      if (hasMatch) {
        anyHasMatch = true;
      }
    }
    if (anyLoading) return false;
    return !anyHasMatch;
  }
}

class _HeroBanner extends ConsumerWidget {
  const _HeroBanner({required this.selectedGenreId});

  final int? selectedGenreId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trending = ref.watch(trendingProvider);
    return trending.when(
      loading: () => const Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: SizedBox(height: 220, child: Card(child: LoadingView())),
      ),
      error: (error, _) => const SizedBox.shrink(),
      data: (page) {
        final items = selectedGenreId == null
            ? page.items
            : page.items
                .where((m) => m.genreIds.contains(selectedGenreId))
                .toList();
        if (items.isEmpty) return const SizedBox.shrink();
        final movie = items.first;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: _HeroBannerCard(movie: movie),
        );
      },
    );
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
        onTap: () => context.push('/movie/${movie.id}'),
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
                    errorWidget: (context, _, _) => _BackdropFallback(),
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

class _MovieSection extends ConsumerWidget {
  const _MovieSection({
    required this.title,
    required this.provider,
    required this.onRetry,
    required this.selectedGenreId,
  });

  final String title;
  final FutureProvider<MoviePage> provider;
  final VoidCallback onRetry;
  final int? selectedGenreId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncValue = ref.watch(provider);

    if (selectedGenreId != null) {
      final page = asyncValue.value;
      if (page != null) {
        final hasMatch =
            page.items.any((m) => m.genreIds.contains(selectedGenreId));
        if (!hasMatch) return const SizedBox.shrink();
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: title),
          const SizedBox(height: 12),
          SizedBox(
            height: 320,
            child: asyncValue.when(
              loading: () => const LoadingView(),
              error: (error, _) =>
                  ErrorView(message: _messageFor(error), onRetry: onRetry),
              data: (page) {
                final items = selectedGenreId == null
                    ? page.items
                    : page.items
                        .where((m) => m.genreIds.contains(selectedGenreId))
                        .toList();
                if (items.isEmpty) {
                  if (selectedGenreId != null) {
                    return const SizedBox.shrink();
                  }
                  return const EmptyView(
                    icon: Icons.movie_outlined,
                    title: 'No movies found',
                    subtitle: 'Check back later for new titles.',
                  );
                }
                return HorizontalMovieList(items: items);
              },
            ),
          ),
        ],
      ),
    );
  }
}

String _messageFor(Object error) {
  if (error is AppException) return error.message;
  return 'Something went wrong.';
}

class _MovieCardTile extends StatelessWidget {
  const _MovieCardTile({required this.movie});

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
