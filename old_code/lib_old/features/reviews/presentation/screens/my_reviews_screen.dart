import 'package:cached_network_image/cached_network_image.dart';
import 'package:cinelog/core/constants.dart';
import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/core/widgets/async_value_view.dart';
import 'package:cinelog/core/widgets/empty_view.dart';
import 'package:cinelog/core/widgets/rating_stars.dart';
import 'package:cinelog/features/reviews/domain/review.dart';
import 'package:cinelog/features/reviews/presentation/providers/review_providers.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Screen showing the current user's reviews.
class MyReviewsScreen extends ConsumerWidget {
  /// Creates a [MyReviewsScreen].
  const MyReviewsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(myReviewsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('My Reviews')),
      body: AsyncValueView<List<Review>>(
        asyncValue: reviewsAsync,
        onRetry: () => ref.invalidate(myReviewsProvider),
        builder: (reviews) {
          if (reviews.isEmpty) {
            return EmptyView(
              icon: Icons.rate_review_outlined,
              title: 'No reviews yet',
              subtitle: 'Movies you review will appear here.',
              action: FilledButton(
                onPressed: () => context.go('/search'),
                child: const Text('Find a movie'),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: reviews.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final review = reviews[index];
              return _MyReviewTile(review: review);
            },
          );
        },
      ),
    );
  }
}

class _MyReviewTile extends ConsumerWidget {
  const _MyReviewTile({required this.review});
  final Review review;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = review.createdAt == null
        ? null
        : DateFormat.yMMMd().format(review.createdAt!);
    final posterUrl = review.moviePosterPath == null
        ? null
        : '${Constants.tmdbImageBaseUrl}${Constants.imageSizeW185}${review.moviePosterPath}';

    return Dismissible(
      key: ValueKey('my-review-${review.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.red),
      ),
      confirmDismiss: (_) => _confirmDelete(context),
      onDismissed: (_) => _delete(context, ref),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.push('/movie/${review.movieId}'),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 72,
                  child: AspectRatio(
                    aspectRatio: 2 / 3,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: posterUrl == null
                          ? Container(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                            )
                          : CachedNetworkImage(
                              imageUrl: posterUrl,
                              fit: BoxFit.cover,
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        review.movieTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      RatingStars(rating: review.rating, size: 16),
                      if (date != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          date,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: Theme.of(context).hintColor),
                        ),
                      ],
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Review actions',
                  onSelected: (value) async {
                    if (value == 'delete') {
                      final ok = await _confirmDelete(context);
                      if (ok == true && context.mounted) {
                        await _delete(context, ref);
                      }
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<bool?> _confirmDelete(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete review?'),
        content: Text('Delete your review for "${review.movieTitle}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    await ref.read(reviewEditorProvider.notifier).delete(review.movieId);
    if (!context.mounted) return;
    final state = ref.read(reviewEditorProvider);
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    if (state.hasError) {
      final err = state.error;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            err is AppException ? err.message : 'Something went wrong.',
          ),
        ),
      );
    } else {
      messenger.showSnackBar(const SnackBar(content: Text('Review deleted')));
    }
  }
}
