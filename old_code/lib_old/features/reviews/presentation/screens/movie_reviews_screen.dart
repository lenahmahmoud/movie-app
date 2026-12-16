import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/core/widgets/async_value_view.dart';
import 'package:cinelog/core/widgets/empty_view.dart';
import 'package:cinelog/core/widgets/rating_stars.dart';
import 'package:cinelog/features/auth/presentation/providers/auth_providers.dart';
import 'package:cinelog/features/movies/presentation/providers/movie_providers.dart';
import 'package:cinelog/features/reviews/domain/rating_summary.dart';
import 'package:cinelog/features/reviews/domain/review.dart';
import 'package:cinelog/features/reviews/presentation/providers/review_providers.dart';
import 'package:cinelog/features/reviews/presentation/widgets/review_card.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Screen showing all reviews for a movie.
class MovieReviewsScreen extends ConsumerWidget {
  /// Creates a [MovieReviewsScreen].
  const MovieReviewsScreen({super.key, required this.movieId});

  /// TMDB movie id.
  final int movieId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(movieReviewsProvider(movieId));
    final summaryAsync = ref.watch(ratingSummaryProvider(movieId));
    final detailsAsync = ref.watch(movieDetailsProvider(movieId));
    final uid = ref.watch(authStateProvider).value?.uid;

    final title = detailsAsync.value?.title ?? 'Reviews';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: AsyncValueView<List<Review>>(
        asyncValue: reviewsAsync,
        onRetry: () => ref.invalidate(movieReviewsProvider(movieId)),
        builder: (reviews) {
          final sorted = [...reviews];
          if (uid != null) {
            sorted.sort((a, b) {
              final aMine = a.userId == uid;
              final bMine = b.userId == uid;
              if (aMine == bMine) return 0;
              return aMine ? -1 : 1;
            });
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SummaryHeader(summaryAsync: summaryAsync),
              const SizedBox(height: 16),
              if (sorted.isEmpty)
                EmptyView(
                  icon: Icons.rate_review_outlined,
                  title: 'No reviews yet',
                  subtitle:
                      'Be the first to share your thoughts about this movie.',
                  action: FilledButton(
                    onPressed: () => context.push('/movie/$movieId/review'),
                    child: const Text('Write a review'),
                  ),
                )
              else
                ...sorted.map((review) {
                  final isOwn = uid != null && review.userId == uid;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ReviewCard(
                      review: review,
                      isOwn: isOwn,
                      onEdit: isOwn
                          ? () => context.push('/movie/$movieId/review')
                          : null,
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryHeader extends StatelessWidget {
  const _SummaryHeader({required this.summaryAsync});
  final AsyncValue<RatingSummary> summaryAsync;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return summaryAsync.when(
      loading: () => const LinearProgressIndicator(),
      error: (e, _) => Text(
        e is AppException ? e.message : 'Could not load rating summary.',
        style: theme.textTheme.bodyMedium,
      ),
      data: (summary) {
        final count = summary.count;
        final avg = summary.average;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Community reviews', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            if (count == 0)
              Text(
                'No reviews yet',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.hintColor,
                ),
              )
            else
              Row(
                children: [
                  RatingStars(rating: avg ?? 0),
                  const SizedBox(width: 8),
                  Text(
                    '${(avg ?? 0).toStringAsFixed(1)} • $count ${count == 1 ? 'review' : 'reviews'}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
          ],
        );
      },
    );
  }
}
