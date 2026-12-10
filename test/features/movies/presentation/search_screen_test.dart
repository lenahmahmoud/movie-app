import 'package:cinelog/features/movies/domain/genre.dart';
import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/movies/domain/movie_details.dart';
import 'package:cinelog/features/movies/domain/movie_page.dart';
import 'package:cinelog/features/movies/domain/movie_repository.dart';
import 'package:cinelog/features/movies/domain/movie_watch_providers.dart';
import 'package:cinelog/features/movies/presentation/providers/movie_providers.dart';
import 'package:cinelog/features/movies/presentation/screens/search_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeRepo implements MovieRepository {
  _FakeRepo({this.searchResult, this.searchError});
  MoviePage? searchResult;
  Object? searchError;
  int searchCalls = 0;

  @override
  Future<MoviePage> search(String query, int page) async {
    searchCalls++;
    if (searchError != null) throw searchError!;
    return searchResult ?? const MoviePage(items: [], page: 1, totalPages: 1);
  }

  @override
  Future<MoviePage> trending() async =>
      const MoviePage(items: [], page: 1, totalPages: 1);
  @override
  Future<MoviePage> popular(int page) async =>
      const MoviePage(items: [], page: 1, totalPages: 1);
  @override
  Future<MoviePage> nowPlaying(int page) async =>
      const MoviePage(items: [], page: 1, totalPages: 1);
  @override
  Future<MoviePage> topRated(int page) async =>
      const MoviePage(items: [], page: 1, totalPages: 1);
  @override
  Future<MovieDetails> details(int id) async => throw UnimplementedError();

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

Movie _movie(int id, String title) => Movie(
  id: id,
  title: title,
  posterPath: null,
  backdropPath: null,
  overview: '',
  releaseDate: '2024-01-01',
  voteAverage: 7.0,
);

Widget _app(MovieRepository repo) {
  final router = GoRouter(
    initialLocation: '/search',
    routes: [
      GoRoute(path: '/search', builder: (_, _) => const SearchScreen()),
      GoRoute(
        path: '/movie/:id',
        builder: (_, s) =>
            Scaffold(body: Text('Movie ${s.pathParameters['id']}')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [movieRepositoryProvider.overrideWithValue(repo)],
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets('shows idle state', (tester) async {
    await tester.pumpWidget(_app(_FakeRepo()));
    expect(find.text('Search for a movie'), findsOneWidget);
  });

  testWidgets('shows loading then results', (tester) async {
    final repo = _FakeRepo(
      searchResult: MoviePage(
        items: [_movie(1, 'Batman Begins')],
        page: 1,
        totalPages: 1,
      ),
    );
    await tester.pumpWidget(_app(repo));
    await tester.enterText(find.byType(TextField), 'batman');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(find.text('Batman Begins'), findsOneWidget);
  });

  testWidgets('shows empty state', (tester) async {
    final repo = _FakeRepo(
      searchResult: const MoviePage(items: [], page: 1, totalPages: 1),
    );
    await tester.pumpWidget(_app(repo));
    await tester.enterText(find.byType(TextField), 'zzzzzz');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(find.text("No movies found for 'zzzzzz'"), findsOneWidget);
  });

  testWidgets('shows error state and retries', (tester) async {
    final repo = _FakeRepo(searchError: Exception('boom'));
    await tester.pumpWidget(_app(repo));
    await tester.enterText(find.byType(TextField), 'batman');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(find.text('Something went wrong.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    repo.searchError = null;
    repo.searchResult = MoviePage(
      items: [_movie(1, 'Batman Begins')],
      page: 1,
      totalPages: 1,
    );
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Batman Begins'), findsOneWidget);
  });

  testWidgets('tapping movie card navigates to details', (tester) async {
    final repo = _FakeRepo(
      searchResult: MoviePage(
        items: [_movie(42, 'Batman Begins')],
        page: 1,
        totalPages: 1,
      ),
    );
    await tester.pumpWidget(_app(repo));
    await tester.enterText(find.byType(TextField), 'batman');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Batman Begins'));
    await tester.pumpAndSettle();

    expect(find.text('Movie 42'), findsOneWidget);
  });
}
