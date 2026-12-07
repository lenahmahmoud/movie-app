import 'package:firebase_auth/firebase_auth.dart';

/// An authenticated CineLog user, sourced from Firebase Auth.
///
/// Immutable; equality and hash code are based on all three fields.
class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.displayName,
  });

  final String uid;
  final String email;
  final String displayName;

  /// Creates an [AppUser] from a Firebase [User].
  factory AppUser.fromFirebaseUser(User user) {
    return AppUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? '',
    );
  }

  /// Creates an [AppUser] from a Firestore document map.
  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      uid: map['uid'] as String? ?? '',
      email: map['email'] as String? ?? '',
      displayName: map['displayName'] as String? ?? '',
    );
  }

  /// Serialises this user to a map (uid, email, displayName).
  Map<String, dynamic> toMap() {
    return {'uid': uid, 'email': email, 'displayName': displayName};
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AppUser &&
            runtimeType == other.runtimeType &&
            uid == other.uid &&
            email == other.email &&
            displayName == other.displayName;
  }

  @override
  int get hashCode {
    return Object.hash(uid, email, displayName);
  }

  @override
  String toString() {
    return 'AppUser(uid: $uid, email: $email, displayName: $displayName)';
  }
}
