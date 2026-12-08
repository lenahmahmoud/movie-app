import 'dart:async';

import 'package:cinelog/features/auth/domain/app_user.dart';
import 'package:cinelog/features/auth/presentation/providers/auth_providers.dart';
import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/movies/domain/movie_details.dart';
import 'package:cinelog/features/movies/presentation/providers/movie_providers.dart';
import 'package:cinelog/features/reviews/domain/rating_summary.dart';
import 'package:cinelog/features/reviews/domain/review.dart';
import 'package:cinelog/features/reviews/domain/review_repository.dart';
import 'package:cinelog/features/reviews/presentation/providers/review_providers.dart';
import 'package:cinelog/features/reviews/presentation/screens/movie_reviews_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeReviewRepo implements ReviewRepository {
  _FakeReviewRepo({required this.reviews});
  final List<Review> reviews;

  @override
  Stream<List<Review>> watchForMovie(int movieId, {int limit = 50}) =>
      Stream.value(reviews.where((r) => r.movieId == movieId).toList());

  @override
  Stream<Review?> watchMine(String uid, int movieId) => Stream.value(
    reviews.where((r) => r.movieId == movieId && r.userId == uid).firstOrNull,
  );

  @override
  Stream<List<Review>> watchByUser(String uid) =>
      Stream.value(reviews.where((r) => r.userId == uid).toList());

  @override
  Future<RatingSummary> summary(int movieId) async {
    final list = reviews.where((r) => r.movieId == movieId).toList();
    if (list.isEmpty) return RatingSummary.empty;
    final avg = list.map((r) => r.rating).reduce((a, b) => a + b) / list.length;
    return RatingSummary(average: avg, count: list.length);
  }

  @override
  Future<void> save(
    String uid,
    String userName,
    Movie movieOrStub,
    double rating,
    String text,
    bool hasSpoilers,
  ) async {}

  @override
  Future<void> delete(String uid, int movieId) async {}
}

void main() {
  testWidgets(
    'spoiler hidden then revealed and own review pinned with You label',
    (tester) async {
      final reviews = <Review>[
        Review(
          id: '10_u2',
          movieId: 10,
          movieTitle: 'Inception',
          moviePosterPath: null,
          userId: 'u2',
          userName: 'Bob',
          rating: 3.0,
          text: 'Spoiler text',
          hasSpoilers: true,
          createdAt: DateTime(2026, 1, 2),
          updatedAt: DateTime(2026, 1, 2),
        ),
        Review(
          id: '10_u1',
          movieId: 10,
          movieTitle: 'Inception',
          moviePosterPath: null,
          userId: 'u1',
          userName: 'Alice',
          rating: 4.0,
          text: 'Mine',
          hasSpoilers: false,
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(
              (ref) => Stream.value(
                const AppUser(
                  uid: 'u1',
                  email: 'a@a.com',
                  displayName: 'Alice',
                ),
              ),
            ),
            reviewRepositoryProvider.overrideWithValue(
              _FakeReviewRepo(reviews: reviews),
            ),
            movieDetailsProvider.overrideWith(
              (ref, id) async => const MovieDetails(
                id: 10,
                title: 'Inception',
                posterPath: null,
                backdropPath: null,
                overview: '',
                releaseDate: '2010-07-16',
                voteAverage: 8.8,
                voteCount: 100,
                tagline: '',
                runtime: 120,
                genres: [],
                cast: [],
                trailerKey: null,
              ),
            ),
          ],
          child: const MaterialApp(home: MovieReviewsScreen(movieId: 10)),
        ),
      );
      await tester.pumpAndSettle();

      // Own review pinned first (Alice/u1 should appear before Bob/u2)
      final alicePos = tester.getTopLeft(find.text('Alice'));
      final bobPos = tester.getTopLeft(find.text('Bob'));
      expect(alicePos.dy < bobPos.dy, isTrue);
      expect(find.text('You'), findsOneWidget);
      expect(find.byTooltip('Edit review'), findsOneWidget);

      // Spoiler hidden
      expect(find.text('Spoiler - tap to reveal'), findsOneWidget);
      expect(find.text('Spoiler text'), findsNothing);

      await tester.tap(find.text('Spoiler - tap to reveal'));
      await tester.pumpAndSettle();
      expect(find.text('Spoiler text'), findsOneWidget);
    },
  );
}
