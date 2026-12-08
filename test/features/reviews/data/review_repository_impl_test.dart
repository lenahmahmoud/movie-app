import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/reviews/data/review_repository_impl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ReviewRepositoryImpl', () {
    late FakeFirebaseFirestore firestore;
    late ReviewRepositoryImpl repo;

    const movie = Movie(
      id: 10,
      title: 'Inception',
      posterPath: '/p.jpg',
      backdropPath: '/b.jpg',
      overview: 'Dreams',
      releaseDate: '2010-07-16',
      voteAverage: 8.8,
    );

    setUp(() {
      firestore = FakeFirebaseFirestore();
      repo = ReviewRepositoryImpl(firestore: firestore);
    });

    test('save creates correct document with deterministic id', () async {
      await repo.save('u1', 'Alice', movie, 4.5, ' Great ', true);

      final doc = await firestore.collection('reviews').doc('10_u1').get();
      expect(doc.exists, isTrue);
      final data = doc.data()!;
      expect(data['movieId'], 10);
      expect(data['movieTitle'], 'Inception');
      expect(data['moviePosterPath'], '/p.jpg');
      expect(data['userId'], 'u1');
      expect(data['userName'], 'Alice');
      expect(data['rating'], 4.5);
      expect(data['text'], 'Great'); // trimmed
      expect(data['hasSpoilers'], true);
      expect(data['createdAt'], isNotNull);
      expect(data['updatedAt'], isNotNull);
    });

    test(
      'save updates existing review and preserves createdAt/userId/movieId',
      () async {
        await repo.save('u1', 'Alice', movie, 4.0, 'Old', false);
        final before = await firestore.collection('reviews').doc('10_u1').get();
        final createdAtBefore = before.data()!['createdAt'];

        await repo.save('u1', 'Alice Renamed', movie, 5.0, 'New text', true);
        final after = await firestore.collection('reviews').doc('10_u1').get();
        final data = after.data()!;

        expect(data['createdAt'], createdAtBefore);
        expect(data['userId'], 'u1');
        expect(data['movieId'], 10);
        expect(data['rating'], 5.0);
        expect(data['text'], 'New text');
        expect(data['hasSpoilers'], true);
        expect(data['userName'], 'Alice Renamed');
        expect(data['updatedAt'], isNotNull);
      },
    );

    test('two quick saves do not create duplicate documents', () async {
      await Future.wait([
        repo.save('u1', 'Alice', movie, 3.0, 'A', false),
        repo.save('u1', 'Alice', movie, 4.0, 'B', false),
      ]);
      final snap = await firestore.collection('reviews').get();
      expect(snap.docs.length, 1);
      expect(snap.docs.single.id, '10_u1');
    });

    test('delete removes the correct review', () async {
      await repo.save('u1', 'Alice', movie, 4.0, 'Hi', false);
      await repo.save('u2', 'Bob', movie, 3.0, 'Yo', false);

      await repo.delete('u1', 10);

      expect(
        (await firestore.collection('reviews').doc('10_u1').get()).exists,
        isFalse,
      );
      expect(
        (await firestore.collection('reviews').doc('10_u2').get()).exists,
        isTrue,
      );
    });

    test('watchForMovie returns reviews ordered by createdAt desc', () async {
      await firestore.collection('reviews').doc('10_u1').set({
        'movieId': 10,
        'movieTitle': 'Inception',
        'moviePosterPath': '/p.jpg',
        'userId': 'u1',
        'userName': 'Alice',
        'rating': 4.0,
        'text': 'First',
        'hasSpoilers': false,
        'createdAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
        'updatedAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
      });
      await firestore.collection('reviews').doc('10_u2').set({
        'movieId': 10,
        'movieTitle': 'Inception',
        'moviePosterPath': '/p.jpg',
        'userId': 'u2',
        'userName': 'Bob',
        'rating': 5.0,
        'text': 'Second',
        'hasSpoilers': false,
        'createdAt': Timestamp.fromDate(DateTime(2026, 1, 2)),
        'updatedAt': Timestamp.fromDate(DateTime(2026, 1, 2)),
      });

      final items = await repo.watchForMovie(10).first;
      expect(items.map((r) => r.userId).toList(), ['u2', 'u1']);
    });

    test('watchByUser returns only requested user reviews', () async {
      await repo.save('u1', 'Alice', movie, 4.0, 'Mine', false);
      await repo.save('u2', 'Bob', movie, 3.0, 'Not mine', false);
      final otherMovie = Movie(
        id: 11,
        title: 'Other',
        posterPath: null,
        backdropPath: null,
        overview: '',
        releaseDate: null,
        voteAverage: 0,
      );
      await repo.save('u1', 'Alice', otherMovie, 5.0, 'Mine too', false);

      final mine = await repo.watchByUser('u1').first;
      expect(mine.length, 2);
      expect(mine.every((r) => r.userId == 'u1'), isTrue);
    });

    test('watchMine emits null then review', () async {
      final first = await repo.watchMine('u1', 10).first;
      expect(first, isNull);

      await repo.save('u1', 'Alice', movie, 4.0, 'Hi', false);

      final second = await repo.watchMine('u1', 10).firstWhere((r) => r != null);
      expect(second!.id, '10_u1');
    });

    test('summary returns empty when no reviews', () async {
      final summary = await repo.summary(10);
      expect(summary.count, 0);
      expect(summary.average, isNull);
    });

    test('summary returns correct average and count', () async {
      await repo.save('u1', 'Alice', movie, 4.0, 'A', false);
      await repo.save('u2', 'Bob', movie, 5.0, 'B', false);
      await repo.save('u3', 'Cara', movie, 3.0, 'C', false);

      final summary = await repo.summary(10);
      expect(summary.count, 3);
      expect(summary.average, closeTo(4.0, 0.001));
    });

    test('invalid rating is rejected', () async {
      expect(
        () => repo.save('u1', 'Alice', movie, 0.0, 'bad', false),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => repo.save('u1', 'Alice', movie, 5.3, 'bad', false),
        throwsA(isA<ValidationException>()),
      );
    });

    test('rating-only review is accepted', () async {
      await repo.save('u1', 'Alice', movie, 4.5, '', false);
      final doc = await firestore.collection('reviews').doc('10_u1').get();
      expect(doc.exists, isTrue);
      expect(doc.data()!['text'], '');
    });

    test('text is trimmed and 2000-char limit enforced', () async {
      await repo.save('u1', 'Alice', movie, 4.0, '  hello  ', false);
      final doc = await firestore.collection('reviews').doc('10_u1').get();
      expect(doc.data()!['text'], 'hello');

      final longText = 'a' * 2001;
      expect(
        () => repo.save('u1', 'Alice', movie, 4.0, longText, false),
        throwsA(isA<ValidationException>()),
      );
    });

    test(
      'delete cannot remove another user\'s review (deterministic per-user doc id)',
      () async {
        await firestore.collection('reviews').doc('10_u1').set({
          'movieId': 10,
          'movieTitle': 'Inception',
          'moviePosterPath': '/p.jpg',
          'userId': 'u1',
          'userName': 'Alice',
          'rating': 4.0,
          'text': 'Original',
          'hasSpoilers': false,
          'createdAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
          'updatedAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
        });

        // u2 deleting targets doc 10_u2 only; u1's review must remain.
        await repo.delete('u2', 10);

        final doc = await firestore.collection('reviews').doc('10_u1').get();
        expect(doc.exists, isTrue);
        expect(doc.data()!['text'], 'Original');
      },
    );
  });
}
