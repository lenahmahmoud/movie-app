import 'package:cinelog/features/profile/domain/user_profile.dart';

/// Contract for user profile operations.
abstract class ProfileRepository {
  /// Watches a user profile.
  Stream<UserProfile?> watch(String uid);

  /// Updates display name and bio, and propagates display name to the user's reviews.
  Future<void> update(String uid, String displayName, String bio);

  /// Deletes all user-owned Firestore data (watchlist, reviews, profile doc).
  Future<void> deleteAllUserData(String uid);
}
