import 'package:cinelog/features/auth/data/auth_repository_impl.dart';
import 'package:cinelog/features/auth/domain/app_user.dart';
import 'package:cinelog/features/auth/domain/auth_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provides the concrete [AuthRepository] backed by Firebase.
///
/// Tests override this provider with a fake-backed repository.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    auth: FirebaseAuth.instance,
    firestore: FirebaseFirestore.instance,
  );
});

/// Emits the signed-in [AppUser], or `null` when signed out or while loading.
final authStateProvider = StreamProvider<AppUser?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges();
});
