import 'package:cinelog/core/theme/app_theme.dart';
import 'package:cinelog/core/widgets/rating_stars.dart';
import 'package:cinelog/features/reviews/domain/review.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Displays a single review.
class ReviewCard extends StatefulWidget {
  /// Creates a [ReviewCard].
  const ReviewCard({
    super.key,
    required this.review,
    this.isOwn = false,
    this.showMovieTitle = false,
    this.onEdit,
  });

  /// The review to display.
  final Review review;

  /// Whether this review belongs to the current user.
  final bool isOwn;

  /// Whether to show the movie title (used in My Reviews).
  final bool showMovieTitle;

  /// Called when the user taps Edit on their own review.
  final VoidCallback? onEdit;

  @override
  State<ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends State<ReviewCard> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    final review = widget.review;
    final date = review.createdAt == null
        ? ''
        : DateFormat.yMMMd().format(review.createdAt!);
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: kCineLogSurface,
                  child: Text(
                    _initials(review.userName),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: kCineLogPrimaryText,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              review.userName,
                              style: theme.textTheme.titleSmall,
                            ),
                          ),
                          if (widget.isOwn)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary.withValues(
                                  alpha: 0.15,
                                ),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'You',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          RatingStars(rating: review.rating, size: 16),
                          const SizedBox(width: 8),
                          if (date.isNotEmpty)
                            Text(
                              date,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.hintColor,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (widget.isOwn && widget.onEdit != null)
                  IconButton(
                    tooltip: 'Edit review',
                    onPressed: widget.onEdit,
                    icon: const Icon(Icons.edit_outlined),
                  ),
              ],
            ),
            if (widget.showMovieTitle) ...[
              const SizedBox(height: 8),
              Text(
                review.movieTitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (review.text.trim().isEmpty)
              Text(
                'No written review.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.hintColor,
                  fontStyle: FontStyle.italic,
                ),
              )
            else if (review.hasSpoilers && !_revealed)
              InkWell(
                key: const Key('spoiler-tile'),
                onTap: () => setState(() => _revealed = true),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.visibility_off_outlined, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'Spoiler - tap to reveal',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              )
            else
              Text(review.text, style: theme.textTheme.bodyMedium),
          ],
        ),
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
