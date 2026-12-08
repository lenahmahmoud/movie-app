import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/features/profile/data/profile_repository_impl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockFirebaseAuth extends Mock implements FirebaseAuth {}

class _MockUser extends Mock implements User {}

void main() {
  group('ProfileRepositoryImpl', () {
    late FakeFirebaseFirestore firestore;
    late _MockFirebaseAuth auth;
    late _MockUser user;
    late ProfileRepositoryImpl repo;

    setUp(() {
      firestore = FakeFirebaseFirestore();
      auth = _MockFirebaseAuth();
      user = _MockUser();
      when(() => auth.currentUser).thenReturn(user);
      when(() => user.uid).thenReturn('u1');
      when(() => user.updateDisplayName(any())).thenAnswer((_) async {});
      repo = ProfileRepositoryImpl(firestore: firestore, auth: auth);
    });

    test('watch emits profile when exists', () async {
      await firestore.collection('users').doc('u1').set({
        'displayName': 'Alice',
        'bio': 'Hi',
        'createdAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
        'updatedAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
      });

      final profile = await repo.watch('u1').first;
      expect(profile, isNotNull);
      expect(profile!.uid, 'u1');
      expect(profile.displayName, 'Alice');
      expect(profile.bio, 'Hi');
    });

    test('watch emits null when profile missing', () async {
      final profile = await repo.watch('u1').first;
      expect(profile, isNull);
    });

    test('update updates profile and propagates userName to only this user reviews', () async {
      await firestore.collection('users').doc('u1').set({
        'displayName': 'Old',
        'bio': 'Hi',
        'createdAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
        'updatedAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
      });
      await firestore.collection('reviews').doc('10_u1').set({
        'movieId': 10,
        'movieTitle': 'M1',
        'moviePosterPath': null,
        'userId': 'u1',
        'userName': 'Old',
        'rating': 4.0,
        'text': 'A',
        'hasSpoilers': false,
        'createdAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
        'updatedAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
      });
      await firestore.collection('reviews').doc('10_u2').set({
        'movieId': 10,
        'movieTitle': 'M1',
        'moviePosterPath': null,
        'userId': 'u2',
        'userName': 'Other',
        'rating': 3.0,
        'text': 'B',
        'hasSpoilers': false,
        'createdAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
        'updatedAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
      });

      await repo.update('u1', 'New Name', 'New bio');

      final profile = await firestore.collection('users').doc('u1').get();
      expect(profile.data()!['displayName'], 'New Name');
      expect(profile.data()!['bio'], 'New bio');

      final mine = await firestore.collection('reviews').doc('10_u1').get();
      expect(mine.data()!['userName'], 'New Name');
      expect(mine.data()!['rating'], 4.0); // unchanged
      expect(mine.data()!['text'], 'A');
      expect(mine.data()!['movieId'], 10);

      final other = await firestore.collection('reviews').doc('10_u2').get();
      expect(other.data()!['userName'], 'Other');

      verify(() => user.updateDisplayName('New Name')).called(1);
    });

    test('update propagates across more than 400 reviews (batching)', () async {
      await firestore.collection('users').doc('u1').set({
        'displayName': 'Old',
        'bio': '',
        'createdAt': Timestamp.now(),
        'updatedAt': Timestamp.now(),
      });
      for (var i = 0; i < 401; i++) {
        await firestore.collection('reviews').doc('${i}_u1').set({
          'movieId': i,
          'movieTitle': 'M$i',
          'moviePosterPath': null,
          'userId': 'u1',
          'userName': 'Old',
          'rating': 4.0,
          'text': 't',
          'hasSpoilers': false,
          'createdAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
          'updatedAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
        });
      }

      await repo.update('u1', 'Batched', '');

      final snap = await firestore
          .collection('reviews')
          .where('userId', isEqualTo: 'u1')
          .get();
      expect(snap.docs.length, 401);
      expect(snap.docs.every((d) => d.data()['userName'] == 'Batched'), isTrue);
    });

    test('update rejects invalid input', () async {
      expect(
        () => repo.update('u1', '', 'bio'),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => repo.update('u1', 'A' * 51, 'bio'),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => repo.update('u1', 'Ok', 'B' * 161),
        throwsA(isA<ValidationException>()),
      );
    });

    test('update prevents updating another user profile', () async {
      expect(
        () => repo.update('u2', 'Name', 'Bio'),
        throwsA(isA<AuthException>()),
      );
      verifyNever(() => user.updateDisplayName(any()));
    });

    test(
      'deleteAllUserData removes watchlist, reviews, and user doc only for uid',
      () async {
        await firestore
            .collection('users')
            .doc('u1')
            .collection('watchlist')
            .doc('1')
            .set({'movieId': 1});
        await firestore
            .collection('users')
            .doc('u1')
            .collection('watchlist')
            .doc('2')
            .set({'movieId': 2});
        await firestore
            .collection('users')
            .doc('u2')
            .collection('watchlist')
            .doc('1')
            .set({'movieId': 1});
        await firestore.collection('reviews').doc('10_u1').set({
          'userId': 'u1',
          'movieId': 10,
        });
        await firestore.collection('reviews').doc('10_u2').set({
          'userId': 'u2',
          'movieId': 10,
        });
        await firestore.collection('users').doc('u1').set({'displayName': 'A'});
        await firestore.collection('users').doc('u2').set({'displayName': 'B'});

        await repo.deleteAllUserData('u1');

        final u1Watch = await firestore
            .collection('users')
            .doc('u1')
            .collection('watchlist')
            .get();
        final u2Watch = await firestore
            .collection('users')
            .doc('u2')
            .collection('watchlist')
            .get();
        expect(u1Watch.docs, isEmpty);
        expect(u2Watch.docs.length, 1);

        expect(
          (await firestore.collection('reviews').doc('10_u1').get()).exists,
          isFalse,
        );
        expect(
          (await firestore.collection('reviews').doc('10_u2').get()).exists,
          isTrue,
        );

        expect(
          (await firestore.collection('users').doc('u1').get()).exists,
          isFalse,
        );
        expect(
          (await firestore.collection('users').doc('u2').get()).exists,
          isTrue,
        );
      },
    );

    test('deleteAllUserData handles more than 400 docs (batching)', () async {
      for (var i = 0; i < 401; i++) {
        await firestore
            .collection('users')
            .doc('u1')
            .collection('watchlist')
            .doc('$i')
            .set({'movieId': i});
      }
      for (var i = 0; i < 401; i++) {
        await firestore.collection('reviews').doc('${i}_u1').set({
          'userId': 'u1',
          'movieId': i,
        });
      }
      await firestore.collection('users').doc('u1').set({'displayName': 'A'});

      await repo.deleteAllUserData('u1');

      final u1Watch = await firestore
          .collection('users')
          .doc('u1')
          .collection('watchlist')
          .get();
      final u1Reviews = await firestore
          .collection('reviews')
          .where('userId', isEqualTo: 'u1')
          .get();
      expect(u1Watch.docs, isEmpty);
      expect(u1Reviews.docs, isEmpty);
      expect(
        (await firestore.collection('users').doc('u1').get()).exists,
        isFalse,
      );
    });
  });
}
