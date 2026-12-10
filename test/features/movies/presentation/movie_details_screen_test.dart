import 'dart:async';

import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/features/auth/domain/app_user.dart';
import 'package:cinelog/features/auth/presentation/providers/auth_providers.dart';
import 'package:cinelog/features/movies/domain/cast_member.dart';
import 'package:cinelog/features/movies/domain/genre.dart';
import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/movies/domain/movie_details.dart';
import 'package:cinelog/features/movies/domain/movie_page.dart';
import 'package:cinelog/features/movies/domain/movie_repository.dart';
import 'package:cinelog/features/movies/domain/movie_watch_providers.dart';
import 'package:cinelog/features/movies/presentation/providers/movie_providers.dart';
import 'package:cinelog/features/movies/presentation/screens/movie_details_screen.dart';
import 'package:cinelog/features/watchlist/domain/watchlist_item.dart';
import 'package:cinelog/features/watchlist/domain/watchlist_repository.dart';
import 'package:cinelog/features/watchlist/presentation/providers/watchlist_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeRepo implements MovieRepository {
  _FakeRepo({this.detailsResult, this.detailsError});
  MovieDetails? detailsResult;
  Object? detailsError;

  @override
  Future<MovieDetails> details(int id) async {
    if (detailsError != null) throw detailsError!;
    return detailsResult!;
  }

  @override
  Future<MoviePage> trending() async => const MoviePage(items: [], page: 1, totalPages: 1);
  @override
  Future<MoviePage> popular(int page) async => const MoviePage(items: [], page: 1, totalPages: 1);
  @override
  Future<MoviePage> nowPlaying(int page) async => const MoviePage(items: [], page: 1, totalPages: 1);
  @override
  Future<MoviePage> topRated(int page) async => const MoviePage(items: [], page: 1, totalPages: 1);
  @override
  Future<MoviePage> search(String query, int page) async => const MoviePage(items: [], page: 1, totalPages: 1);

  @override
  Future<List<Genre>> genres() async => const <Genre>[];

  @override
  Future<MoviePage> discover({
    int page = 1,
    int? genreId,
    int? year,
    double? minRating,
    String? sortBy,
    int? minVoteCount,
  }) async =>
      const MoviePage(items: [], page: 1, totalPages: 1);

  @override
  Future<WatchProviderCountry?> watchProviders(int id) async => null;
}

class _FakeWatchlistRepo implements WatchlistRepository {
  @override
  Stream<List<WatchlistItem>> watch(String uid) => Stream.value(const []);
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

MovieDetails _details({
  String title = 'Inception',
  String? posterPath,
  String? backdropPath,
  String tagline = 'Dream big',
  String overview = 'A thief enters dreams.',
  List<CastMember> cast = const [],
  String? trailerKey,
  int? runtime = 148,
}) {
  return MovieDetails(
    id: 1,
    title: title,
    posterPath: posterPath,
    backdropPath: backdropPath,
    overview: overview,
    releaseDate: '2010-07-16',
    voteAverage: 8.8,
    tagline: tagline,
    runtime: runtime,
    voteCount: 1000,
    genres: const ['Action', 'Sci-Fi'],
    cast: cast,
    trailerKey: trailerKey,
  );
}

Widget _app(_FakeRepo repo) {
  final router = GoRouter(
    initialLocation: '/movie/1',
    routes: [
      GoRoute(path: '/movie/:id', builder: (_, _) => const MovieDetailsScreen(movieId: 1)),
      GoRoute(path: '/home', builder: (_, _) => const Scaffold(body: Text('Home'))),
    ],
  );
  return ProviderScope(
    overrides: [
      movieRepositoryProvider.overrideWithValue(repo),
      watchlistRepositoryProvider.overrideWithValue(_FakeWatchlistRepo()),
      authStateProvider.overrideWith((ref) => Stream.value(const AppUser(uid: 'u1', email: 'a@a.com', displayName: 'A'))),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets('shows loading state', (tester) async {
    final completer = Completer<MovieDetails>();
    final router = GoRouter(
      initialLocation: '/movie/1',
      routes: [
        GoRoute(
          path: '/movie/:id',
          builder: (_, _) => const MovieDetailsScreen(movieId: 1),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          movieDetailsProvider(1).overrideWith((ref) => completer.future),
          watchlistRepositoryProvider.overrideWithValue(_FakeWatchlistRepo()),
          authStateProvider.overrideWith((ref) => Stream.value(const AppUser(uid: 'u1', email: 'a@a.com', displayName: 'A'))),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('shows error state and retry', (tester) async {
    final repo = _FakeRepo(detailsError: const NetworkException('A network error occurred. Check your connection.'));
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.text('A network error occurred. Check your connection.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('shows not found screen on 404', (tester) async {
    final repo = _FakeRepo(detailsError: const NotFoundException('The requested item was not found.'));
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.text('Movie not found'), findsWidgets);
    expect(find.text('Back'), findsOneWidget);
  });

  testWidgets('renders details with missing poster/backdrop/cast/tagline/overview/trailer', (tester) async {
    final repo = _FakeRepo(detailsResult: _details(posterPath: null, backdropPath: null, tagline: '', overview: '', cast: const [], trailerKey: null));
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.text('Inception'), findsWidgets);
    expect(find.text('No overview available.'), findsOneWidget);
    expect(find.text('No cast information available.'), findsOneWidget);
    expect(find.text('Watch trailer'), findsNothing);
    expect(find.byIcon(Icons.movie), findsWidgets);
  });

  testWidgets('renders cast with initials fallback and trailer button', (tester) async {
    final repo = _FakeRepo(detailsResult: _details(
      cast: const [CastMember(id: 1, name: 'Leonardo DiCaprio', character: 'Cobb', profilePath: null)],
      trailerKey: 'abc123',
    ));
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.text('Leonardo DiCaprio'), findsOneWidget);
    expect(find.text('Cobb'), findsOneWidget);
    expect(find.text('LD'), findsOneWidget);
    expect(find.text('Watch trailer'), findsOneWidget);
  });
}
