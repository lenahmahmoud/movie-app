import 'package:cinelog/features/movies/domain/cast_member.dart';
import 'package:cinelog/features/movies/domain/genre.dart';
import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/movies/domain/movie_details.dart';
import 'package:cinelog/features/movies/domain/movie_page.dart';
import 'package:cinelog/features/movies/domain/movie_repository.dart';
import 'package:cinelog/features/movies/domain/movie_watch_providers.dart';
import 'package:cinelog/features/movies/presentation/providers/movie_providers.dart';
import 'package:cinelog/features/movies/presentation/screens/home_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class FakeMovieRepository implements MovieRepository {
  FakeMovieRepository({
    List<Movie>? trending,
    List<Movie>? nowPlaying,
    List<Movie>? popular,
    List<Movie>? topRated,
    this.trendingError,
    this.nowPlayingError,
    this.popularError,
    this.topRatedError,
  }) : trendingMovies = trending ?? _defaultMovies('Trending'),
       nowPlayingMovies = nowPlaying ?? _defaultMovies('Now Playing'),
       popularMovies = popular ?? _defaultMovies('Popular'),
       topRatedMovies = topRated ?? _defaultMovies('Top Rated');

  final List<Movie> trendingMovies;
  final List<Movie> nowPlayingMovies;
  final List<Movie> popularMovies;
  final List<Movie> topRatedMovies;

  Object? trendingError;
  Object? nowPlayingError;
  Object? popularError;
  Object? topRatedError;

  int trendingCalls = 0;
  int nowPlayingCalls = 0;
  int popularCalls = 0;
  int topRatedCalls = 0;

  static List<Movie> _defaultMovies(String prefix) {
    return [
      Movie(
        id: prefix.hashCode.abs() % 100000,
        title: '$prefix Movie',
        posterPath: null,
        backdropPath: null,
        overview: '$prefix overview',
        releaseDate: '2024-01-01',
        voteAverage: 8.2,
      ),
    ];
  }

  MoviePage _page(List<Movie> items) =>
      MoviePage(items: items, page: 1, totalPages: 1);

  @override
  Future<MoviePage> trending() async {
    trendingCalls++;
    if (trendingError != null) throw trendingError!;
    return _page(trendingMovies);
  }

  @override
  Future<MoviePage> popular(int page) async {
    popularCalls++;
    if (popularError != null) throw popularError!;
    return _page(popularMovies);
  }

  @override
  Future<MoviePage> nowPlaying(int page) async {
    nowPlayingCalls++;
    if (nowPlayingError != null) throw nowPlayingError!;
    return _page(nowPlayingMovies);
  }

  @override
  Future<MoviePage> topRated(int page) async {
    topRatedCalls++;
    if (topRatedError != null) throw topRatedError!;
    return _page(topRatedMovies);
  }

  @override
  Future<MoviePage> search(String query, int page) async => _page(const []);

  @override
  Future<MovieDetails> details(int id) async {
    return MovieDetails(
      id: id,
      title: 'Details',
      posterPath: null,
      backdropPath: null,
      overview: '',
      releaseDate: null,
      voteAverage: 0,
      tagline: '',
      runtime: null,
      voteCount: 0,
      genres: const [],
      cast: const <CastMember>[],
      trailerKey: null,
    );
  }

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
      _page(const []);

  @override
  Future<WatchProviderCountry?> watchProviders(int id) async => null;
}

Widget _buildApp({required FakeMovieRepository repo, GoRouter? router}) {
  final effectiveRouter =
      router ??
      GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: '/movie/:id',
            builder: (context, state) =>
                Scaffold(body: Text('Movie ${state.pathParameters['id']}')),
          ),
        ],
      );

  return ProviderScope(
    overrides: [movieRepositoryProvider.overrideWithValue(repo)],
    child: MaterialApp.router(routerConfig: effectiveRouter),
  );
}

void main() {
  testWidgets('Home displays the four movie sections', (tester) async {
    final repo = FakeMovieRepository();
    await tester.pumpWidget(_buildApp(repo: repo));
    await tester.pumpAndSettle();

    expect(find.text('Trending This Week'), findsOneWidget);
    expect(find.text('Now Playing'), findsOneWidget);
    expect(find.text('Popular'), findsOneWidget);
    expect(find.text('Top Rated'), findsOneWidget);
  });

  testWidgets('shows movies from all sections and hero banner', (tester) async {
    final repo = FakeMovieRepository(
      trending: const [
        Movie(
          id: 101,
          title: 'Trending Hero',
          posterPath: null,
          backdropPath: null,
          overview: 'x',
          releaseDate: '2024-05-01',
          voteAverage: 9.1,
        ),
      ],
      nowPlaying: const [
        Movie(
          id: 201,
          title: 'Now Playing Movie',
          posterPath: null,
          backdropPath: null,
          overview: 'x',
          releaseDate: '2023-01-01',
          voteAverage: 7.0,
        ),
      ],
      popular: const [
        Movie(
          id: 301,
          title: 'Popular Movie',
          posterPath: null,
          backdropPath: null,
          overview: 'x',
          releaseDate: '2022-01-01',
          voteAverage: 6.5,
        ),
      ],
      topRated: const [
        Movie(
          id: 401,
          title: 'Top Rated Movie',
          posterPath: null,
          backdropPath: null,
          overview: 'x',
          releaseDate: '2021-01-01',
          voteAverage: 8.9,
        ),
      ],
    );

    await tester.pumpWidget(_buildApp(repo: repo));
    await tester.pumpAndSettle();

    expect(find.text('Trending Hero'), findsWidgets); // hero + card
    expect(find.text('Now Playing Movie'), findsOneWidget);
    expect(find.text('Popular Movie'), findsOneWidget);
    expect(find.text('Top Rated Movie'), findsOneWidget);
    expect(find.text('Featured'), findsOneWidget);
  });

  testWidgets('tapping a movie card navigates to movie details route', (
    tester,
  ) async {
    final repo = FakeMovieRepository(
      trending: const [
        Movie(
          id: 101,
          title: 'Trending Hero',
          posterPath: null,
          backdropPath: null,
          overview: '',
          releaseDate: '2024-01-01',
          voteAverage: 8.0,
        ),
      ],
      popular: const [
        Movie(
          id: 301,
          title: 'Popular Movie',
          posterPath: null,
          backdropPath: null,
          overview: '',
          releaseDate: '2022-01-01',
          voteAverage: 6.5,
        ),
      ],
    );

    await tester.pumpWidget(_buildApp(repo: repo));
    await tester.pumpAndSettle();

    final target = find.text('Popular Movie');
    await tester.scrollUntilVisible(
      target,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();

    expect(find.text('Movie 301'), findsOneWidget);
  });

  testWidgets('tapping the hero banner navigates to the correct movie', (
    tester,
  ) async {
    final repo = FakeMovieRepository(
      trending: const [
        Movie(
          id: 101,
          title: 'Trending Hero',
          posterPath: null,
          backdropPath: null,
          overview: '',
          releaseDate: '2024-01-01',
          voteAverage: 8.0,
        ),
      ],
    );

    await tester.pumpWidget(_buildApp(repo: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Trending Hero').first);
    await tester.pumpAndSettle();

    expect(find.text('Movie 101'), findsOneWidget);
  });

  testWidgets(
    'one failing section shows inline error while others remain visible',
    (tester) async {
      final repo = FakeMovieRepository(popularError: Exception('boom'));

      await tester.pumpWidget(_buildApp(repo: repo));
      await tester.pumpAndSettle();

      expect(find.text('Trending Movie'), findsWidgets);
      expect(find.text('Now Playing Movie'), findsOneWidget);
      expect(find.text('Top Rated Movie'), findsOneWidget);
      // Popular section shows its own error view.
      expect(find.text('Something went wrong.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    },
  );

  testWidgets('retry refreshes only the failing section', (tester) async {
    final repo = FakeMovieRepository(popularError: Exception('boom'));

    await tester.pumpWidget(_buildApp(repo: repo));
    await tester.pumpAndSettle();

    final beforeTrending = repo.trendingCalls;
    final beforeNowPlaying = repo.nowPlayingCalls;
    final beforeTopRated = repo.topRatedCalls;
    final beforePopular = repo.popularCalls;

    repo.popularError = null;
    final retry = find.text('Retry');
    await tester.scrollUntilVisible(
      retry,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(retry);
    await tester.pumpAndSettle();

    expect(repo.popularCalls, greaterThan(beforePopular));
    expect(repo.trendingCalls, beforeTrending);
    expect(repo.nowPlayingCalls, beforeNowPlaying);
    expect(repo.topRatedCalls, beforeTopRated);
    expect(find.text('Popular Movie'), findsOneWidget);
  });

  testWidgets('empty sections display the appropriate empty state', (
    tester,
  ) async {
    final repo = FakeMovieRepository(
      trending: const [],
      nowPlaying: const [],
      popular: const [],
      topRated: const [],
    );

    await tester.pumpWidget(_buildApp(repo: repo));
    await tester.pumpAndSettle();

    expect(find.text('No movies found'), findsNWidgets(4));
  });

  testWidgets('missing posters display the placeholder icon', (tester) async {
    final repo = FakeMovieRepository(
      trending: const [
        Movie(
          id: 1,
          title: 'No Poster',
          posterPath: null,
          backdropPath: null,
          overview: '',
          releaseDate: '2024-01-01',
          voteAverage: 5.0,
        ),
      ],
      nowPlaying: const [],
      popular: const [],
      topRated: const [],
    );

    await tester.pumpWidget(_buildApp(repo: repo));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.movie), findsWidgets);
  });

  testWidgets('pull-to-refresh invalidates all four providers', (tester) async {
    final repo = FakeMovieRepository();

    await tester.pumpWidget(_buildApp(repo: repo));
    await tester.pumpAndSettle();

    final t1 = repo.trendingCalls;
    final n1 = repo.nowPlayingCalls;
    final p1 = repo.popularCalls;
    final tr1 = repo.topRatedCalls;

    await tester.drag(find.byType(RefreshIndicator), const Offset(0, 300));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(repo.trendingCalls, greaterThan(t1));
    expect(repo.nowPlayingCalls, greaterThan(n1));
    expect(repo.popularCalls, greaterThan(p1));
    expect(repo.topRatedCalls, greaterThan(tr1));
  });
}
