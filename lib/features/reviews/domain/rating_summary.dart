/// Aggregate rating summary for a movie.
class RatingSummary {
  /// Creates a [RatingSummary].
  const RatingSummary({required this.average, required this.count});

  /// Average rating, or null when there are no reviews.
  final double? average;

  /// Number of reviews.
  final int count;

  /// Empty summary.
  static const RatingSummary empty = RatingSummary(average: null, count: 0);
}
