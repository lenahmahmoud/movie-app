import 'package:cinelog/features/auth/domain/app_user.dart';
import 'package:cinelog/features/auth/presentation/providers/auth_providers.dart';
import 'package:cinelog/features/profile/domain/profile_repository.dart';
import 'package:cinelog/features/profile/domain/user_profile.dart';
import 'package:cinelog/features/profile/presentation/providers/profile_providers.dart';
import 'package:cinelog/features/profile/presentation/screens/profile_screen.dart';
import 'package:cinelog/features/reviews/domain/review.dart';
import 'package:cinelog/features/reviews/presentation/providers/review_providers.dart';
import 'package:cinelog/features/watchlist/domain/watchlist_item.dart';
import 'package:cinelog/features/watchlist/presentation/providers/watchlist_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockProfileRepo extends Mock implements ProfileRepository {}

void main() {
  testWidgets('ProfileScreen shows profile and stats', (tester) async {
    final repo = _MockProfileRepo();
    when(() => repo.watch('u1')).thenAnswer(
      (_) => Stream.value(
        UserProfile(
          uid: 'u1',
          displayName: 'Alice',
          bio: 'Movie fan',
          createdAt: DateTime(2026, 1, 1),
        ),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileRepositoryProvider.overrideWithValue(repo),
          authStateProvider.overrideWith(
            (ref) => Stream.value(
              const AppUser(uid: 'u1', email: 'a@a.com', displayName: 'Alice'),
            ),
          ),
          watchlistProvider.overrideWith(
            (ref) => Stream.value([
              WatchlistItem(
                movieId: 1,
                title: 'A',
                posterPath: null,
                releaseDate: '2026-01-01',
                voteAverage: 7.0,
                status: WatchStatus.watched,
                addedAt: DateTime(2026, 1, 1),
                watchedAt: DateTime(2026, 1, 2),
              ),
              WatchlistItem(
                movieId: 2,
                title: 'B',
                posterPath: null,
                releaseDate: '2026-01-01',
                voteAverage: 6.0,
                status: WatchStatus.planned,
                addedAt: DateTime(2026, 1, 1),
                watchedAt: null,
              ),
            ]),
          ),
          myReviewsProvider.overrideWith(
            (ref) => Stream.value([
              Review(
                id: '1_u1',
                movieId: 1,
                movieTitle: 'A',
                moviePosterPath: null,
                userId: 'u1',
                userName: 'Alice',
                rating: 4,
                text: 'Nice',
                hasSpoilers: false,
                createdAt: DateTime(2026, 1, 1),
                updatedAt: DateTime(2026, 1, 1),
              ),
            ]),
          ),
        ],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Alice'), findsWidgets);
    expect(find.text('Movie fan'), findsOneWidget);
    expect(find.text('Watched'), findsOneWidget);
    expect(find.text('Want to watch'), findsOneWidget);
    expect(find.text('Reviews'), findsWidgets);
    expect(
      find.text('1'),
      findsNWidgets(3),
    ); // watched, planned, reviews counts
  });
}
