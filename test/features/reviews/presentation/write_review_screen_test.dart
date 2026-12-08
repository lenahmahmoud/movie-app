import 'package:cinelog/features/auth/domain/app_user.dart';
import 'package:cinelog/features/auth/presentation/providers/auth_providers.dart';
import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/movies/domain/movie_details.dart';
import 'package:cinelog/features/movies/presentation/providers/movie_providers.dart';
import 'package:cinelog/features/reviews/domain/rating_summary.dart';
import 'package:cinelog/features/reviews/domain/review.dart';
import 'package:cinelog/features/reviews/domain/review_repository.dart';
import 'package:cinelog/features/reviews/presentation/providers/review_providers.dart';
import 'package:cinelog/features/reviews/presentation/screens/write_review_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeReviewRepo implements ReviewRepository {
  Review? mine;
  bool saved = false;
  @override
  Stream<List<Review>> watchForMovie(int movieId, {int limit = 50}) =>
      Stream.value(const []);
  @override
  Stream<Review?> watchMine(String uid, int movieId) => Stream.value(mine);
  @override
  Stream<List<Review>> watchByUser(String uid) => Stream.value(const []);
  @override
  Future<RatingSummary> summary(int movieId) async => RatingSummary.empty;
  @override
  Future<void> save(
    String uid,
    String userName,
    Movie movieOrStub,
    double rating,
    String text,
    bool hasSpoilers,
  ) async {
    saved = true;
  }

  @override
  Future<void> delete(String uid, int movieId) async {}
}

const _details = MovieDetails(
  id: 10,
  title: 'Inception',
  posterPath: null,
  backdropPath: null,
  overview: 'Dreams',
  releaseDate: '2010-07-16',
  voteAverage: 8.8,
  voteCount: 100,
  tagline: '',
  runtime: 120,
  genres: [],
  cast: [],
  trailerKey: null,
);

void main() {
  testWidgets('shows validation error when saving without rating', (
    tester,
  ) async {
    final repo = _FakeReviewRepo();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => Stream.value(
              const AppUser(uid: 'u1', email: 'a@a.com', displayName: 'Alice'),
            ),
          ),
          reviewRepositoryProvider.overrideWithValue(repo),
          movieDetailsProvider.overrideWith((ref, id) async => _details),
        ],
        child: const MaterialApp(home: WriteReviewScreen(movieId: 10)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('save-review')));
    await tester.pumpAndSettle();

    expect(find.text('Rating is required.'), findsOneWidget);
    expect(repo.saved, isFalse);
  });
}
