import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/reviews/domain/rating_summary.dart';
import 'package:cinelog/features/reviews/domain/review.dart';

/// Contract for review storage and queries.
abstract class ReviewRepository {
  /// Watches reviews for a movie, newest first.
  Stream<List<Review>> watchForMovie(int movieId, {int limit = 50});

  /// Watches the current user's review for a movie.
  Stream<Review?> watchMine(String uid, int movieId);

  /// Watches all reviews by a user, newest first.
  Stream<List<Review>> watchByUser(String uid);

  /// Returns aggregate rating summary for a movie.
  Future<RatingSummary> summary(int movieId);

  /// Creates or updates the current user's review for a movie.
  Future<void> save(
    String uid,
    String userName,
    Movie movieOrStub,
    double rating,
    String text,
    bool hasSpoilers,
  );

  /// Deletes the current user's review for a movie.
  Future<void> delete(String uid, int movieId);
}
