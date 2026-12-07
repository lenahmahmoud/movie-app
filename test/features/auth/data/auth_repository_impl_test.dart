import 'package:cinelog/features/auth/data/auth_repository_impl.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MockFirebaseAuth auth;
  late FakeFirebaseFirestore firestore;
  late AuthRepositoryImpl repository;

  setUp(() {
    auth = MockFirebaseAuth();
    firestore = FakeFirebaseFirestore();
    repository = AuthRepositoryImpl(auth: auth, firestore: firestore);
  });

  group('AuthRepositoryImpl', () {
    test('signIn signs in and exposes the current user', () async {
      final credential = await auth.createUserWithEmailAndPassword(
        email: 'ada@example.com',
        password: 'password1',
      );
      await repository.signIn('ada@example.com', 'password1');

      expect(repository.currentUser, isNotNull);
      expect(repository.currentUser!.uid, credential.user!.uid);
    });

    test('register creates the user document with the right shape', () async {
      await repository.register('Ada Lovelace', 'ada@example.com', 'password1');

      final user = auth.currentUser;
      expect(user, isNotNull);
      final snapshot = await firestore.collection('users').doc(user!.uid).get();
      final data = snapshot.data();
      expect(data, isNotNull);
      expect(data!['displayName'], 'Ada Lovelace');
      expect(data['bio'], '');
      expect(data.containsKey('email'), isFalse);
    });

    test('register trims and lowercases the email', () async {
      await repository.register('Ada', '  ADA@Example.COM ', 'password1');

      expect(auth.currentUser?.email, 'ada@example.com');
    });

    test('signOut signs the current user out', () async {
      await repository.register('Ada Lovelace', 'ada@example.com', 'password1');
      expect(auth.currentUser, isNotNull);

      await repository.signOut();

      expect(repository.currentUser, isNull);
    });
  });
}
