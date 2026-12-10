import 'dart:async';

import 'package:cinelog/features/movies/domain/genre.dart';
import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/movies/domain/movie_details.dart';
import 'package:cinelog/features/movies/domain/movie_page.dart';
import 'package:cinelog/features/movies/domain/movie_repository.dart';
import 'package:cinelog/features/movies/domain/movie_watch_providers.dart';
import 'package:cinelog/features/movies/presentation/controllers/search_controller.dart';
import 'package:cinelog/features/movies/presentation/providers/movie_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeRepo implements MovieRepository {
  _FakeRepo({this.onSearch});
  final Future<MoviePage> Function(String query, int page)? onSearch;
  final List<String> calls = [];

  @override
  Future<MoviePage> search(String query, int page) async {
    calls.add('$query:$page');
    if (onSearch != null) return onSearch!(query, page);
    return MoviePage(
      items: [
        Movie(
          id: page,
          title: '$query $page',
          posterPath: null,
          backdropPath: null,
          overview: '',
          releaseDate: '2024-01-01',
          voteAverage: 1,
        ),
      ],
      page: page,
      totalPages: 2,
    );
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
  voteAverage: 5,
);

void main() {
  group('SearchQueryNotifier', () {
    test('debounces 500ms and updates query', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(searchQueryProvider.notifier).updateQuery('batman');
      expect(container.read(searchQueryProvider), '');

      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(container.read(searchQueryProvider), '');

      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(container.read(searchQueryProvider), 'batman');
    });

    test('queries shorter than 2 chars do not trigger search query', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(searchQueryProvider.notifier).updateQuery('a');
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(container.read(searchQueryProvider), '');
    });

    test('typing quickly produces only final query and one request', () async {
      final repo = _FakeRepo();
      final container = ProviderContainer(
        overrides: [movieRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(searchQueryProvider.notifier);
      notifier.updateQuery('b');
      await Future<void>.delayed(const Duration(milliseconds: 100));
      notifier.updateQuery('ba');
      await Future<void>.delayed(const Duration(milliseconds: 100));
      notifier.updateQuery('bat');
      await Future<void>.delayed(const Duration(milliseconds: 100));
      notifier.updateQuery('batm');
      await Future<void>.delayed(const Duration(milliseconds: 600));
      // trigger/evaluate provider
      await container.read(searchResultsProvider.future);

      expect(container.read(searchQueryProvider), 'batm');
      expect(repo.calls.where((c) => c.endsWith(':1')).length, 1);
      expect(repo.calls.single, 'batm:1');
    });
  });

  group('SearchResultsNotifier', () {
    test('new query resets old results', () async {
      final repo = _FakeRepo();
      final container = ProviderContainer(
        overrides: [movieRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      container.read(searchQueryProvider.notifier).updateQuery('batman');
      await Future<void>.delayed(const Duration(milliseconds: 600));
      await container.read(searchResultsProvider.future);
      expect(
        container.read(searchResultsProvider).value!.items.first.title,
        'batman 1',
      );

      container.read(searchQueryProvider.notifier).updateQuery('superman');
      await Future<void>.delayed(const Duration(milliseconds: 600));
      await container.read(searchResultsProvider.future);
      final items = container.read(searchResultsProvider).value!.items;
      expect(items.first.title, 'superman 1');
      expect(items.any((m) => m.title.contains('batman')), isFalse);
    });

    test('older responses arriving later are ignored', () async {
      final completers = <String, Completer<MoviePage>>{};
      final repo = _FakeRepo(
        onSearch: (query, page) {
          final c = Completer<MoviePage>();
          completers['$query:$page'] = c;
          return c.future;
        },
      );
      final container = ProviderContainer(
        overrides: [movieRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      container.read(searchQueryProvider.notifier).updateQuery('batman');
      await Future<void>.delayed(const Duration(milliseconds: 600));
      // trigger build
      container.read(searchResultsProvider);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      container.read(searchQueryProvider.notifier).updateQuery('superman');
      await Future<void>.delayed(const Duration(milliseconds: 600));
      container.read(searchResultsProvider);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      // Complete superman first.
      completers['superman:1']!.complete(
        MoviePage(items: [_movie(2, 'Superman')], page: 1, totalPages: 1),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      // Then complete old batman.
      completers['batman:1']!.complete(
        MoviePage(items: [_movie(1, 'Batman')], page: 1, totalPages: 1),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final state = container.read(searchResultsProvider).value!;
      expect(state.query, 'superman');
      expect(state.items.single.title, 'Superman');
    });

    test('pagination loads next page and stops at last page', () async {
      final repo = _FakeRepo(
        onSearch: (query, page) async {
          return MoviePage(
            items: [_movie(page, '$query page $page')],
            page: page,
            totalPages: 2,
          );
        },
      );
      final container = ProviderContainer(
        overrides: [movieRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      container.read(searchQueryProvider.notifier).updateQuery('batman');
      await Future<void>.delayed(const Duration(milliseconds: 600));
      await container.read(searchResultsProvider.future);

      await container.read(searchResultsProvider.notifier).loadMore();
      var state = container.read(searchResultsProvider).value!;
      expect(state.items.length, 2);
      expect(state.hasMore, isFalse);

      await container.read(searchResultsProvider.notifier).loadMore();
      state = container.read(searchResultsProvider).value!;
      expect(state.items.length, 2); // no extra fetch
      expect(repo.calls.where((c) => c.startsWith('batman:')).length, 2);
    });

    test('multiple loadMore calls do not create duplicate requests and no duplicates appear', () async {
      final completer = Completer<MoviePage>();
      var callCount = 0;
      final repo = _FakeRepo(
        onSearch: (query, page) {
          callCount++;
          if (page == 1) {
            return Future.value(
              MoviePage(items: [_movie(1, 'A')], page: 1, totalPages: 3),
            );
          }
          return completer.future;
        },
      );
      final container = ProviderContainer(
        overrides: [movieRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      container.read(searchQueryProvider.notifier).updateQuery('batman');
      await Future<void>.delayed(const Duration(milliseconds: 600));
      await container.read(searchResultsProvider.future);

      final f1 = container.read(searchResultsProvider.notifier).loadMore();
      final f2 = container.read(searchResultsProvider.notifier).loadMore();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(callCount, 2); // page 1 + one page 2

      completer.complete(
        MoviePage(
          items: [_movie(1, 'A'), _movie(2, 'B')],
          page: 2,
          totalPages: 3,
        ),
      );
      await Future.wait([f1, f2]);
      final state = container.read(searchResultsProvider).value!;
      expect(state.items.map((m) => m.id).toSet().length, state.items.length);
      expect(state.items.length, 2);
    });
  });
}
