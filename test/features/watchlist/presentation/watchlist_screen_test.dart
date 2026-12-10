import 'package:cinelog/features/auth/domain/app_user.dart';
import 'package:cinelog/features/auth/presentation/providers/auth_providers.dart';
import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/watchlist/domain/watchlist_item.dart';
import 'package:cinelog/features/watchlist/domain/watchlist_repository.dart';
import 'package:cinelog/features/watchlist/presentation/providers/watchlist_providers.dart';
import 'package:cinelog/features/watchlist/presentation/screens/watchlist_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeWatchlistRepo implements WatchlistRepository {
  _FakeWatchlistRepo(this.items);
  final List<WatchlistItem> items;

  @override
  Stream<List<WatchlistItem>> watch(String uid) => Stream.value(items);
  @override
  Stream<WatchlistItem?> watchOne(String uid, int movieId) => Stream.value(null);
  @override
  Future<void> add(String uid, Movie movie) async {}
  @override
  Future<void> setStatus(String uid, int movieId, WatchStatus status) async {}
  @override
  Future<void> remove(String uid, int movieId) async {}
  @override
  Future<void> restore(String uid, WatchlistItem item) async {}
  @override
  Future<void> markAsWatched(String uid, Movie movie) async {}
}

Widget _app(List<WatchlistItem> items) {
  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: (_, _) => const WatchlistScreen()),
    GoRoute(path: '/search', builder: (_, _) => const Scaffold(body: Text('Search Screen'))),
    GoRoute(path: '/movie/:id', builder: (_, s) => Scaffold(body: Text('Movie ${s.pathParameters['id']}'))),
  ]);
  return ProviderScope(
    overrides: [
      authStateProvider.overrideWith((ref) => Stream.value(const AppUser(uid: 'u1', email: 'a@a.com', displayName: 'A'))),
      watchlistRepositoryProvider.overrideWithValue(_FakeWatchlistRepo(items)),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets('shows empty states and explore button navigates to search', (tester) async {
    await tester.pumpWidget(_app(const []));
    await tester.pumpAndSettle();

    expect(find.text('Your watchlist is empty'), findsOneWidget);
    await tester.tap(find.text('Explore movies').first);
    await tester.pumpAndSettle();
    expect(find.text('Search Screen'), findsOneWidget);
  });

  testWidgets('shows planned and watched tabs with counts and items', (tester) async {
    final items = [
      WatchlistItem(movieId: 1, title: 'Planned Movie', posterPath: null, releaseDate: '2024-01-01', voteAverage: 7.5, status: WatchStatus.planned, addedAt: DateTime(2024, 1, 1), watchedAt: null),
      WatchlistItem(movieId: 2, title: 'Watched Movie', posterPath: null, releaseDate: '2023-01-01', voteAverage: 8.0, status: WatchStatus.watched, addedAt: DateTime(2024, 1, 2), watchedAt: DateTime(2024, 2, 1)),
    ];

    await tester.pumpWidget(_app(items));
    await tester.pumpAndSettle();

    expect(find.text('Want to watch (1)'), findsOneWidget);
    expect(find.text('Watched (1)'), findsOneWidget);
    expect(find.text('Planned Movie'), findsOneWidget);

    await tester.tap(find.text('Watched (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Watched Movie'), findsOneWidget);
    expect(find.textContaining('Watched on'), findsOneWidget);
  });
}
