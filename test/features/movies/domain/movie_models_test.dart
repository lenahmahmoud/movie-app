import 'package:cinelog/features/movies/domain/cast_member.dart';
import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/movies/domain/movie_details.dart';
import 'package:cinelog/features/movies/domain/movie_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Movie', () {
    test('parses complete valid JSON', () {
      final movie = Movie.fromJson(const {
        'id': 10,
        'title': 'Inception',
        'poster_path': '/p.jpg',
        'backdrop_path': '/b.jpg',
        'overview': 'Dreams.',
        'release_date': '2010-07-16',
        'vote_average': 8.8,
      });

      expect(movie.id, 10);
      expect(movie.title, 'Inception');
      expect(movie.posterPath, '/p.jpg');
      expect(movie.backdropPath, '/b.jpg');
      expect(movie.overview, 'Dreams.');
      expect(movie.releaseDate, '2010-07-16');
      expect(movie.voteAverage, 8.8);
      expect(movie.releaseYear, 2010);
    });

    test('handles missing optional keys', () {
      final movie = Movie.fromJson(const {'id': 1});

      expect(movie.id, 1);
      expect(movie.title, 'Untitled');
      expect(movie.posterPath, isNull);
      expect(movie.backdropPath, isNull);
      expect(movie.overview, '');
      expect(movie.releaseDate, isNull);
      expect(movie.voteAverage, 0);
      expect(movie.releaseYear, isNull);
    });

    test('uses fallback for null title', () {
      final movie = Movie.fromJson(const {'id': 2, 'title': null});
      expect(movie.title, 'Untitled');
    });

    test('empty release_date becomes null', () {
      final movie = Movie.fromJson(const {'id': 3, 'release_date': ''});
      expect(movie.releaseDate, isNull);
      expect(movie.releaseYear, isNull);
    });

    test('valid release date produces correct releaseYear', () {
      final movie = Movie.fromJson(const {
        'id': 4,
        'release_date': '1999-03-31',
      });
      expect(movie.releaseYear, 1999);
    });

    test('invalid or incomplete dates return null year', () {
      expect(
        Movie.fromJson(const {'id': 5, 'release_date': '199'}).releaseYear,
        isNull,
      );
      expect(
        Movie.fromJson(const {'id': 6, 'release_date': 'abcd-01-01'})
            .releaseYear,
        isNull,
      );
      expect(
        Movie.fromJson(const {'id': 7, 'release_date': '20'}).releaseYear,
        isNull,
      );
    });

    test('supports equality and toJson', () {
      final a = Movie.fromJson(const {
        'id': 1,
        'title': 'A',
        'poster_path': null,
        'backdrop_path': null,
        'overview': '',
        'release_date': null,
        'vote_average': 1.0,
      });
      final b = Movie.fromJson(a.toJson());
      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });
  });

  group('MovieDetails', () {
    test('parses complete data', () {
      final details = MovieDetails.fromJson(const {
        'id': 10,
        'title': 'Inception',
        'poster_path': '/p.jpg',
        'backdrop_path': '/b.jpg',
        'overview': 'Dreams.',
        'release_date': '2010-07-16',
        'vote_average': 8.8,
        'tagline': 'Your mind is the scene of the crime.',
        'runtime': 148,
        'vote_count': 1000,
        'genres': [
          {'id': 1, 'name': 'Action'},
          {'id': 2, 'name': 'Sci-Fi'},
        ],
        'credits': {
          'cast': [
            {
              'id': 1,
              'name': 'Leo',
              'character': 'Cobb',
              'profile_path': '/leo.jpg',
            },
            {
              'id': 2,
              'name': 'Joseph',
              'character': 'Arthur',
              'profile_path': null,
            },
          ],
        },
        'videos': {
          'results': [
            {'site': 'YouTube', 'type': 'Teaser', 'key': 'teaser'},
            {'site': 'YouTube', 'type': 'Trailer', 'key': 'trailer123'},
          ],
        },
      });

      expect(details.tagline, 'Your mind is the scene of the crime.');
      expect(details.runtime, 148);
      expect(details.voteCount, 1000);
      expect(details.genres, ['Action', 'Sci-Fi']);
      expect(details.cast.length, 2);
      expect(details.cast.first.name, 'Leo');
      expect(details.cast.first.profilePath, '/leo.jpg');
      expect(details.cast.last.profilePath, isNull);
      expect(details.trailerKey, 'trailer123');
      expect(details.releaseYear, 2010);
    });

    test('handles missing optional data', () {
      final details = MovieDetails.fromJson(const {'id': 1});
      expect(details.title, 'Untitled');
      expect(details.tagline, '');
      expect(details.runtime, isNull);
      expect(details.voteCount, 0);
      expect(details.genres, isEmpty);
      expect(details.cast, isEmpty);
      expect(details.trailerKey, isNull);
    });

    test('limits cast to 12 members', () {
      final cast = List.generate(
        15,
        (i) => {
          'id': i,
          'name': 'Actor $i',
          'character': 'Role $i',
          'profile_path': null,
        },
      );
      final details = MovieDetails.fromJson({
        'id': 1,
        'credits': {'cast': cast},
      });
      expect(details.cast.length, 12);
      expect(details.cast.first.name, 'Actor 0');
      expect(details.cast.last.name, 'Actor 11');
    });

    test('selects first YouTube trailer and returns null when missing', () {
      final withTrailer = MovieDetails.fromJson(const {
        'id': 1,
        'videos': {
          'results': [
            {'site': 'YouTube', 'type': 'Clip', 'key': 'clip'},
            {'site': 'Vimeo', 'type': 'Trailer', 'key': 'vimeo'},
            {'site': 'YouTube', 'type': 'Trailer', 'key': 'yt'},
          ],
        },
      });
      expect(withTrailer.trailerKey, 'yt');

      final noTrailer = MovieDetails.fromJson(const {
        'id': 2,
        'videos': {'results': []},
      });
      expect(noTrailer.trailerKey, isNull);
    });
  });

  group('CastMember', () {
    test('parses and handles missing fields', () {
      final cast = CastMember.fromJson(const {'id': 7});
      expect(cast.id, 7);
      expect(cast.name, 'Unknown');
      expect(cast.character, '');
      expect(cast.profilePath, isNull);
    });
  });

  group('MoviePage', () {
    test('parses page data and computes hasMore', () {
      final page = MoviePage.fromJson(const {
        'page': 1,
        'total_pages': 3,
        'results': [
          {'id': 1, 'title': 'A'},
          {'id': 2, 'title': 'B'},
        ],
      });

      expect(page.page, 1);
      expect(page.totalPages, 3);
      expect(page.hasMore, isTrue);
      expect(page.items.length, 2);
      expect(page.items.first.title, 'A');
    });

    test('handles missing results and last page', () {
      final page = MoviePage.fromJson(const {'page': 2, 'total_pages': 2});
      expect(page.items, isEmpty);
      expect(page.hasMore, isFalse);
    });
  });
}
