import 'dart:async';

import 'package:cinelog/features/auth/presentation/providers/auth_providers.dart';
import 'package:cinelog/features/profile/data/profile_repository_impl.dart';
import 'package:cinelog/features/profile/domain/profile_repository.dart';
import 'package:cinelog/features/profile/domain/user_profile.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provides the profile repository.
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepositoryImpl(
    firestore: FirebaseFirestore.instance,
    auth: FirebaseAuth.instance,
  );
});

/// Watches the current user's profile.
final profileProvider = StreamProvider<UserProfile?>((ref) {
  final auth = ref.watch(authStateProvider);
  final user = auth.value;
  if (user == null) return Stream.value(null);
  return ref.watch(profileRepositoryProvider).watch(user.uid);
});

/// Profile edit actions.
class ProfileEditor extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  /// Updates the current user's profile.
  Future<void> saveProfile({
    required String displayName,
    required String bio,
  }) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) {
      state = AsyncError(StateError('Not signed in'), StackTrace.current);
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(profileRepositoryProvider).update(uid, displayName, bio);
      ref.invalidate(profileProvider);
    });
  }
}

/// Provides profile editor actions.
final profileEditorProvider = AsyncNotifierProvider<ProfileEditor, void>(
  ProfileEditor.new,
);

/// Handles the full delete-account flow.
class AccountDeletionNotifier extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  /// Reauthenticates and deletes account + user data.
  Future<void> deleteAccount({required String password}) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) {
      state = AsyncError(StateError('Not signed in'), StackTrace.current);
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).reauthenticate(password);
      await ref.read(profileRepositoryProvider).deleteAllUserData(uid);
      await ref.read(authRepositoryProvider).deleteAccount();
    });
  }
}

/// Provides account deletion actions.
final accountDeletionProvider =
    AsyncNotifierProvider<AccountDeletionNotifier, void>(
      AccountDeletionNotifier.new,
    );
