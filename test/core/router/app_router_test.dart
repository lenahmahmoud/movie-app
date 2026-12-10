import 'package:cinelog/app.dart';
import 'package:cinelog/core/router/app_router.dart';
import 'package:cinelog/features/auth/domain/app_user.dart';
import 'package:cinelog/features/auth/domain/auth_repository.dart';
import 'package:cinelog/features/auth/presentation/providers/auth_providers.dart';
import 'package:cinelog/features/movies/domain/genre.dart';
import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/movies/domain/movie_details.dart';
import 'package:cinelog/features/movies/domain/movie_page.dart';
import 'package:cinelog/features/movies/domain/movie_repository.dart';
import 'package:cinelog/features/movies/domain/movie_watch_providers.dart';
import 'package:cinelog/features/movies/presentation/providers/movie_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('redirectFor', () {
    test('loading redirects to /splash', () {
      expect(redirectFor(const AsyncLoading<AppUser?>(), '/'), '/splash');
      expect(redirectFor(const AsyncLoading<AppUser?>(), '/home'), '/splash');
      expect(redirectFor(const AsyncLoading<AppUser?>(), '/search'), '/splash');
      expect(
        redirectFor(const AsyncLoading<AppUser?>(), '/watchlist'),
        '/splash',
      );
      expect(
        redirectFor(const AsyncLoading<AppUser?>(), '/profile'),
        '/splash',
      );
      expect(redirectFor(const AsyncLoading<AppUser?>(), '/splash'), isNull);
    });

    test(
      'transient loading with previous signed-in user does not bounce route',
      () {
        const user = AppUser(
          uid: 'uid-1',
          email: 'ada@example.com',
          displayName: 'Ada',
        );
        // ignore: invalid_use_of_internal_member
        final loading = const AsyncLoading<AppUser?>().copyWithPrevious(
          const AsyncData<AppUser?>(user),
        );
        expect(redirectFor(loading, '/movie/1'), isNull);
        expect(redirectFor(loading, '/home'), isNull);
      },
    );

    test('signed out redirects to /login except auth routes', () {
      expect(redirectFor(const AsyncData<AppUser?>(null), '/'), '/login');
      expect(redirectFor(const AsyncData<AppUser?>(null), '/home'), '/login');
      expect(redirectFor(const AsyncData<AppUser?>(null), '/search'), '/login');
      expect(
        redirectFor(const AsyncData<AppUser?>(null), '/watchlist'),
        '/login',
      );
      expect(
        redirectFor(const AsyncData<AppUser?>(null), '/profile'),
        '/login',
      );
      expect(
        redirectFor(const AsyncData<AppUser?>(null), '/movie/1'),
        '/login',
      );
      expect(
        redirectFor(const AsyncData<AppUser?>(null), '/movie/1/review'),
        '/login',
      );
      expect(
        redirectFor(const AsyncData<AppUser?>(null), '/profile/edit'),
        '/login',
      );
      expect(
        redirectFor(const AsyncData<AppUser?>(null), '/settings'),
        '/login',
      );
      expect(redirectFor(const AsyncData<AppUser?>(null), '/login'), isNull);
      expect(redirectFor(const AsyncData<AppUser?>(null), '/register'), isNull);
    });

    test('signed in redirects auth routes to /home', () {
      const user = AppUser(
        uid: 'uid-1',
        email: 'ada@example.com',
        displayName: 'Ada',
      );
      expect(redirectFor(const AsyncData<AppUser?>(user), '/'), '/home');
      expect(redirectFor(const AsyncData<AppUser?>(user), '/splash'), '/home');
      expect(redirectFor(const AsyncData<AppUser?>(user), '/login'), '/home');
      expect(
        redirectFor(const AsyncData<AppUser?>(user), '/register'),
        '/home',
      );
    });

    test('signed in stays on other routes', () {
      const user = AppUser(
        uid: 'uid-1',
        email: 'ada@example.com',
        displayName: 'Ada',
      );
      expect(redirectFor(const AsyncData<AppUser?>(user), '/home'), isNull);
      expect(redirectFor(const AsyncData<AppUser?>(user), '/search'), isNull);
      expect(
        redirectFor(const AsyncData<AppUser?>(user), '/watchlist'),
        isNull,
      );
      expect(redirectFor(const AsyncData<AppUser?>(user), '/profile'), isNull);
      expect(redirectFor(const AsyncData<AppUser?>(user), '/movie/1'), isNull);
      expect(redirectFor(const AsyncData<AppUser?>(user), '/settings'), isNull);
    });
  });

  group('CineLogApp startup', () {
    testWidgets('opens Login screen on startup when signed out', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tmdbReadTokenProvider.overrideWithValue('dummy-token'),
            authRepositoryProvider.overrideWithValue(_FakeAuthRepository(null)),
          ],
          child: const CineLogApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget);
    });

    testWidgets('opens Home screen on startup when signed in', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tmdbReadTokenProvider.overrideWithValue('dummy-token'),
            authRepositoryProvider.overrideWithValue(
              _FakeAuthRepository(
                const AppUser(
                  uid: 'uid-1',
                  email: 'ada@example.com',
                  displayName: 'Ada',
                ),
              ),
            ),
            movieRepositoryProvider.overrideWithValue(_FakeMovieRepository()),
          ],
          child: const CineLogApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Trending This Week'), findsOneWidget);
    });
  });
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this._user);

  final AppUser? _user;

  @override
  Stream<AppUser?> authStateChanges() => Stream.value(_user);

  @override
  AppUser? get currentUser => _user;

  @override
  Future<void> signIn(String email, String password) async {}

  @override
  Future<void> register(
    String displayName,
    String email,
    String password,
  ) async {}

  @override
  Future<void> signOut() async {}

  @override
  Future<void> reauthenticate(String password) async {}

  @override
  Future<void> deleteAccount() async {}
}

class _FakeMovieRepository implements MovieRepository {
  const _FakeMovieRepository();

  static const _movie = Movie(
    id: 1,
    title: 'Test Movie',
    posterPath: null,
    backdropPath: null,
    overview: 'Overview',
    releaseDate: '2024-01-01',
    voteAverage: 7.5,
  );

  static const _page = MoviePage(items: [_movie], page: 1, totalPages: 1);

  @override
  Future<MoviePage> trending() async => _page;

  @override
  Future<MoviePage> popular(int page) async => _page;

  @override
  Future<MoviePage> nowPlaying(int page) async => _page;

  @override
  Future<MoviePage> topRated(int page) async => _page;

  @override
  Future<MoviePage> search(String query, int page) async => _page;

  @override
  Future<MovieDetails> details(int id) async => const MovieDetails(
    id: 1,
    title: 'Test Movie',
    posterPath: null,
    backdropPath: null,
    overview: 'Overview',
    releaseDate: '2024-01-01',
    voteAverage: 7.5,
    tagline: '',
    runtime: 100,
    voteCount: 10,
    genres: [],
    cast: [],
    trailerKey: null,
  );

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
      _page;

  @override
  Future<WatchProviderCountry?> watchProviders(int id) async => null;
}
