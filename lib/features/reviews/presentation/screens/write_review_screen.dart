import 'package:cached_network_image/cached_network_image.dart';
import 'package:cinelog/core/constants.dart';
import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/core/widgets/async_value_view.dart';
import 'package:cinelog/core/widgets/error_view.dart';
import 'package:cinelog/core/widgets/loading_view.dart';
import 'package:cinelog/core/widgets/rating_stars.dart';
import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/movies/presentation/providers/movie_providers.dart';
import 'package:cinelog/features/reviews/domain/review.dart';
import 'package:cinelog/features/reviews/presentation/providers/review_providers.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Screen for creating or editing the current user's review for a movie.
class WriteReviewScreen extends ConsumerStatefulWidget {
  /// Creates a [WriteReviewScreen].
  const WriteReviewScreen({super.key, required this.movieId});

  /// TMDB movie id.
  final int movieId;

  @override
  ConsumerState<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends ConsumerState<WriteReviewScreen> {
  final _textController = TextEditingController();
  double? _rating;
  bool _hasSpoilers = false;
  bool _initialized = false;
  bool _saving = false;
  bool _deleting = false;
  String? _ratingError;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _initFromReview(Review? review) {
    if (_initialized) return;
    _initialized = true;
    if (review != null) {
      _rating = review.rating;
      _textController.text = review.text;
      _hasSpoilers = review.hasSpoilers;
    }
  }

  bool _hasChanges(Review? existing) {
    final initialRating = existing?.rating;
    final initialText = existing?.text ?? '';
    final initialSpoilers = existing?.hasSpoilers ?? false;
    return _rating != initialRating ||
        _textController.text != initialText ||
        _hasSpoilers != initialSpoilers;
  }

  Future<bool> _confirmDiscard(Review? existing) async {
    if (!_hasChanges(existing)) return true;
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('You have unsaved changes. Leave without saving?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _save(Movie movie, Review? existing) async {
    if (_saving || _deleting) return;
    if (_rating == null) {
      setState(() => _ratingError = 'Rating is required.');
      return;
    }
    setState(() {
      _ratingError = null;
      _saving = true;
    });
    await ref
        .read(reviewEditorProvider.notifier)
        .save(
          movie: movie,
          rating: _rating!,
          text: _textController.text,
          hasSpoilers: _hasSpoilers,
        );
    if (!mounted) return;
    final state = ref.read(reviewEditorProvider);
    setState(() => _saving = false);
    if (state.hasError) {
      final err = state.error;
      final msg = err is AppException ? err.message : 'Something went wrong.';
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      return;
    }
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(existing == null ? 'Review saved' : 'Review updated'),
      ),
    );
    context.pop();
  }

  Future<void> _delete(Review? existing) async {
    if (existing == null || _saving || _deleting) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete review?'),
        content: const Text('This will permanently delete your review.'),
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
    if (confirm != true || !mounted) return;
    setState(() => _deleting = true);
    await ref.read(reviewEditorProvider.notifier).delete(widget.movieId);
    if (!mounted) return;
    final state = ref.read(reviewEditorProvider);
    setState(() => _deleting = false);
    if (state.hasError) {
      final err = state.error;
      final msg = err is AppException ? err.message : 'Something went wrong.';
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      return;
    }
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Review deleted')));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final detailsAsync = ref.watch(movieDetailsProvider(widget.movieId));
    final myReviewAsync = ref.watch(myReviewProvider(widget.movieId));

    return Scaffold(
      appBar: AppBar(title: const Text('Write a review')),
      body: AsyncValueView(
        asyncValue: detailsAsync,
        onRetry: () => ref.invalidate(movieDetailsProvider(widget.movieId)),
        builder: (details) {
          final movie = Movie(
            id: details.id,
            title: details.title,
            posterPath: details.posterPath,
            backdropPath: details.backdropPath,
            overview: details.overview,
            releaseDate: details.releaseDate,
            voteAverage: details.voteAverage,
          );

          return myReviewAsync.when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorView(
              message: e is AppException ? e.message : 'Something went wrong.',
              onRetry: () => ref.invalidate(myReviewProvider(widget.movieId)),
            ),
            data: (existing) {
              _initFromReview(existing);
              return PopScope(
                canPop: false,
                onPopInvokedWithResult: (didPop, _) async {
                  if (didPop) return;
                  final ok = await _confirmDiscard(existing);
                  if (ok && context.mounted) context.pop();
                },
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _MovieHeader(movie: movie),
                    const SizedBox(height: 24),
                    Text(
                      'Your rating',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    RatingStars(
                      rating: _rating ?? 0,
                      size: 36,
                      onRatingChanged: (v) => setState(() {
                        _rating = v;
                        _ratingError = null;
                      }),
                    ),
                    if (_ratingError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _ratingError!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    TextField(
                      controller: _textController,
                      maxLength: Constants.reviewTextMaxLength,
                      maxLines: 6,
                      minLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Your review (optional)',
                        alignLabelWithHint: true,
                        hintText: 'Share your thoughts about this movie...',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Contains spoilers'),
                      value: _hasSpoilers,
                      onChanged: (v) => setState(() => _hasSpoilers = v),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      key: const Key('save-review'),
                      onPressed: (_saving || _deleting)
                          ? null
                          : () => _save(movie, existing),
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(
                        existing == null ? 'Save review' : 'Update review',
                      ),
                    ),
                    if (existing != null) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        key: const Key('delete-review'),
                        onPressed: (_saving || _deleting)
                            ? null
                            : () => _delete(existing),
                        icon: _deleting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.delete_outline),
                        label: const Text('Delete review'),
                      ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _MovieHeader extends StatelessWidget {
  const _MovieHeader({required this.movie});
  final Movie movie;

  @override
  Widget build(BuildContext context) {
    final url = movie.posterPath == null
        ? null
        : '${Constants.tmdbImageBaseUrl}${Constants.imageSizeW185}${movie.posterPath}';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: AspectRatio(
            aspectRatio: 2 / 3,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: url == null
                  ? Container(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest,
                    )
                  : CachedNetworkImage(imageUrl: url, fit: BoxFit.cover),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(movie.title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              if (movie.releaseYear != null)
                Text(
                  '${movie.releaseYear}',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: Theme.of(context).hintColor),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
