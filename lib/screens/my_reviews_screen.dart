// Screen showing all reviews written by the current user.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cinelog/constants.dart';
import 'package:cinelog/errors.dart';
import 'package:cinelog/main.dart';
import 'package:cinelog/models/review.dart';
import 'package:cinelog/screens/main_screen.dart';
import 'package:cinelog/screens/movie_details_screen.dart';
import 'package:cinelog/services/review_service.dart';
import 'package:cinelog/widgets/empty_view.dart';
import 'package:cinelog/widgets/error_view.dart';
import 'package:cinelog/widgets/loading_view.dart';
import 'package:cinelog/widgets/rating_stars.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class MyReviewsScreen extends StatefulWidget {
  const MyReviewsScreen({super.key});

  @override
  State<MyReviewsScreen> createState() => _MyReviewsScreenState();
}

class _MyReviewsScreenState extends State<MyReviewsScreen> {
  final ReviewService _reviewService = ReviewService();
  int _retryCount = 0;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('My Reviews')),
      body: uid == null
          ? const ErrorView(message: 'Please sign in.')
          : StreamBuilder<List<Review>>(
              key: ValueKey('my-reviews-$uid-$_retryCount'),
              stream: _reviewService.watchByUser(uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView(
                    message: friendlyErrorMessage(snapshot.error!),
                    onRetry: () => setState(() => _retryCount++),
                  );
                }
                final reviews = snapshot.data ?? const <Review>[];
                if (reviews.isEmpty) {
                  return EmptyView(
                    icon: Icons.rate_review_outlined,
                    title: 'No reviews yet',
                    subtitle: 'Movies you review will appear here.',
                    action: FilledButton(
                      onPressed: () {
                        Navigator.of(context)
                            .popUntil((route) => route.isFirst);
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          final ctx = navigatorKey.currentContext;
                          if (ctx != null) {
                            MainScreenTabSwitcher.goTo(ctx, 1);
                          }
                        });
                      },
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

class _MyReviewTile extends StatefulWidget {
  const _MyReviewTile({required this.review});
  final Review review;

  @override
  State<_MyReviewTile> createState() => _MyReviewTileState();
}

class _MyReviewTileState extends State<_MyReviewTile> {
  final ReviewService _reviewService = ReviewService();

  Future<bool?> _confirmDelete() {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete review?'),
        content: Text('Delete your review for "${widget.review.movieTitle}"?'),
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

  Future<void> _delete() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await _reviewService.deleteReview(uid, widget.review.movieId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Review deleted')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(friendlyErrorMessage(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final review = widget.review;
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
      confirmDismiss: (_) => _confirmDelete(),
      onDismissed: (_) => _delete(),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => MovieDetailsScreen(movieId: review.movieId),
              ),
            );
          },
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
                      final ok = await _confirmDelete();
                      if (ok == true) {
                        await _delete();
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
}
