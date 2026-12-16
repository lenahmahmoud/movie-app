// Screen showing all reviews for a movie.

import 'package:cinelog/errors.dart';
import 'package:cinelog/models/movie.dart';
import 'package:cinelog/models/review.dart';
import 'package:cinelog/screens/write_review_screen.dart';
import 'package:cinelog/services/review_service.dart';
import 'package:cinelog/widgets/empty_view.dart';
import 'package:cinelog/widgets/error_view.dart';
import 'package:cinelog/widgets/loading_view.dart';
import 'package:cinelog/widgets/rating_stars.dart';
import 'package:cinelog/widgets/review_card.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

class MovieReviewsScreen extends StatefulWidget {
  const MovieReviewsScreen({super.key, required this.movie});

  final Movie movie;

  @override
  State<MovieReviewsScreen> createState() => _MovieReviewsScreenState();
}

class _MovieReviewsScreenState extends State<MovieReviewsScreen> {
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

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(title: Text(widget.movie.title)),
      body: StreamBuilder<List<Review>>(
        stream: _reviewService.watchForMovie(widget.movie.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: friendlyErrorMessage(snapshot.error!),
              onRetry: () => setState(() {}),
            );
          }

          final reviews = snapshot.data ?? const <Review>[];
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
              _SummaryHeader(
                summaryFuture: _summaryFuture,
                onRetry: _reloadSummary,
              ),
              const SizedBox(height: 16),
              if (sorted.isEmpty)
                EmptyView(
                  icon: Icons.rate_review_outlined,
                  title: 'No reviews yet',
                  subtitle:
                      'Be the first to share your thoughts about this movie.',
                  action: FilledButton(
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              WriteReviewScreen(movie: widget.movie),
                        ),
                      );
                      _reloadSummary();
                    },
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
                          ? () async {
                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      WriteReviewScreen(movie: widget.movie),
                                ),
                              );
                              _reloadSummary();
                            }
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
  const _SummaryHeader({required this.summaryFuture, required this.onRetry});

  final Future<RatingSummary> summaryFuture;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FutureBuilder<RatingSummary>(
      future: summaryFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LinearProgressIndicator();
        }
        if (snapshot.hasError) {
          return Text(
            friendlyErrorMessage(snapshot.error!),
            style: theme.textTheme.bodyMedium,
          );
        }
        final summary = snapshot.data ?? RatingSummary.empty;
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
