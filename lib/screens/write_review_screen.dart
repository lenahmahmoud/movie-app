// Screen for writing or editing your review for a movie.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cinelog/constants.dart';
import 'package:cinelog/errors.dart';
import 'package:cinelog/models/movie.dart';
import 'package:cinelog/models/review.dart';
import 'package:cinelog/services/review_service.dart';
import 'package:cinelog/widgets/error_view.dart';
import 'package:cinelog/widgets/loading_view.dart';
import 'package:cinelog/widgets/rating_stars.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

class WriteReviewScreen extends StatefulWidget {
  const WriteReviewScreen({super.key, required this.movie});

  final Movie movie;

  @override
  State<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends State<WriteReviewScreen> {
  final ReviewService _reviewService = ReviewService();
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

  Future<void> _save(Review? existing) async {
    if (_saving || _deleting) return;
    if (_rating == null) {
      setState(() => _ratingError = 'Rating is required.');
      return;
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _showSnack('Please sign in to review movies.');
      return;
    }
    final userName = FirebaseAuth.instance.currentUser?.displayName?.trim();
    final safeName = (userName == null || userName.isEmpty)
        ? 'Anonymous'
        : userName;

    setState(() {
      _ratingError = null;
      _saving = true;
    });
    try {
      await _reviewService.saveReview(
        uid: uid,
        userName: safeName,
        movie: widget.movie,
        rating: _rating!,
        text: _textController.text,
        hasSpoilers: _hasSpoilers,
      );
      if (!mounted) return;
      _showSnack(existing == null ? 'Review saved' : 'Review updated');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      _showSnack(friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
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

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    setState(() => _deleting = true);
    try {
      await _reviewService.deleteReview(uid, widget.movie.id);
      if (!mounted) return;
      _showSnack('Review deleted');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      _showSnack(friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('Write a review')),
      body: uid == null
          ? const ErrorView(message: 'Please sign in to review movies.')
          : StreamBuilder<Review?>(
              stream: _reviewService.watchMine(uid, widget.movie.id),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !_initialized) {
                  return const LoadingView();
                }
                if (snapshot.hasError && !_initialized) {
                  return ErrorView(
                    message: friendlyErrorMessage(snapshot.error!),
                    onRetry: () => setState(() {}),
                  );
                }

                final existing = snapshot.data;
                _initFromReview(existing);

                return PopScope(
                  canPop: false,
                  onPopInvokedWithResult: (didPop, _) async {
                    if (didPop) return;
                    final ok = await _confirmDiscard(existing);
                    if (ok && context.mounted) Navigator.of(context).pop();
                  },
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _MovieHeader(movie: widget.movie),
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
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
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
                            : () => _save(existing),
                        icon: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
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
