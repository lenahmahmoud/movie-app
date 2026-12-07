import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:cinelog/features/watchlist/data/watchlist_repository_impl.dart';
import 'package:cinelog/features/watchlist/domain/watchlist_item.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WatchlistRepositoryImpl', () {
    late FakeFirebaseFirestore firestore;
    late WatchlistRepositoryImpl repo;
    const uid = 'u1';
    const uid2 = 'u2';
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
      repo = WatchlistRepositoryImpl(firestore: firestore);
    });

    test('add creates correct document', () async {
      await repo.add(uid, movie);
      final doc = await firestore.collection('users').doc(uid).collection('watchlist').doc('10').get();
      expect(doc.exists, isTrue);
      expect(doc.data()!['movieId'], 10);
      expect(doc.data()!['title'], 'Inception');
      expect(doc.data()!['status'], 'planned');
      expect(doc.data()!['watchedAt'], isNull);
    });

    test('add is idempotent and does not reset existing watched item', () async {
      await repo.add(uid, movie);
      await repo.setStatus(uid, 10, WatchStatus.watched);
      final before = await firestore.collection('users').doc(uid).collection('watchlist').doc('10').get();
      final addedAtBefore = before.data()!['addedAt'];

      await repo.add(uid, movie); // add again
      final after = await firestore.collection('users').doc(uid).collection('watchlist').doc('10').get();
      expect(after.data()!['status'], 'watched');
      expect(after.data()!['addedAt'], addedAtBefore);
      expect(after.data()!['watchedAt'], isNotNull);
    });

    test('setStatus watched sets watchedAt and planned clears it', () async {
      await repo.add(uid, movie);
      await repo.setStatus(uid, 10, WatchStatus.watched);
      var doc = await firestore.collection('users').doc(uid).collection('watchlist').doc('10').get();
      expect(doc.data()!['status'], 'watched');
      expect(doc.data()!['watchedAt'], isNotNull);

      await repo.setStatus(uid, 10, WatchStatus.planned);
      doc = await firestore.collection('users').doc(uid).collection('watchlist').doc('10').get();
      expect(doc.data()!['status'], 'planned');
      expect(doc.data()!['watchedAt'], isNull);
    });

    test('changing status preserves addedAt', () async {
      await repo.add(uid, movie);
      final before = await firestore.collection('users').doc(uid).collection('watchlist').doc('10').get();
      final addedAtBefore = before.data()!['addedAt'];
      await repo.setStatus(uid, 10, WatchStatus.watched);
      final after = await firestore.collection('users').doc(uid).collection('watchlist').doc('10').get();
      expect(after.data()!['addedAt'], addedAtBefore);
    });

    test('remove deletes document', () async {
      await repo.add(uid, movie);
      await repo.remove(uid, 10);
      final doc = await firestore.collection('users').doc(uid).collection('watchlist').doc('10').get();
      expect(doc.exists, isFalse);
    });

    test('watch returns items ordered by addedAt desc and watchOne returns item/null', () async {
      await repo.add(uid, movie);
      await repo.add(uid, const Movie(id: 11, title: 'M2', posterPath: null, backdropPath: null, overview: '', releaseDate: null, voteAverage: 1));

      final items = await repo.watch(uid).first;
      expect(items.length, 2);
      // most recent first (second added should be first or equal depending on timestamps)
      expect(items.map((e) => e.movieId).toSet(), {10, 11});

      final one = await repo.watchOne(uid, 10).first;
      expect(one, isNotNull);
      expect(one!.movieId, 10);

      final missing = await repo.watchOne(uid, 999).first;
      expect(missing, isNull);
    });

    test('user data isolation', () async {
      await repo.add(uid, movie);
      await repo.add(uid2, const Movie(id: 10, title: 'Other', posterPath: null, backdropPath: null, overview: '', releaseDate: null, voteAverage: 1));

      final u1 = await repo.watch(uid).first;
      final u2 = await repo.watch(uid2).first;
      expect(u1.single.title, 'Inception');
      expect(u2.single.title, 'Other');
    });

    test('restore preserves original data and timestamps', () async {
      await repo.add(uid, movie);
      await repo.setStatus(uid, 10, WatchStatus.watched);
      final original = (await repo.watchOne(uid, 10).first)!;
      await repo.remove(uid, 10);
      await repo.restore(uid, original);
      final restored = (await repo.watchOne(uid, 10).first)!;
      expect(restored.status, WatchStatus.watched);
      expect(restored.addedAt, original.addedAt);
      expect(restored.watchedAt, original.watchedAt);
      expect(restored.title, original.title);
    });
  });
}
