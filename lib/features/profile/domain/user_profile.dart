import 'package:cloud_firestore/cloud_firestore.dart';

/// A CineLog user profile stored in Firestore.
class UserProfile {
  /// Creates a [UserProfile].
  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.bio,
    required this.createdAt,
  });

  /// Firebase user id (also the document id).
  final String uid;

  /// Display name.
  final String displayName;

  /// Short bio (may be empty).
  final String bio;

  /// Account creation time.
  final DateTime? createdAt;

  /// Creates a [UserProfile] from a Firestore map.
  factory UserProfile.fromMap(String uid, Map<String, dynamic> map) {
    return UserProfile(
      uid: uid,
      displayName: (map['displayName'] as String?) ?? '',
      bio: (map['bio'] as String?) ?? '',
      createdAt: _asDateTime(map['createdAt']),
    );
  }

  /// Serializes to a Firestore map.
  Map<String, dynamic> toMap() {
    return {
      'displayName': displayName,
      'bio': bio,
      'createdAt': createdAt == null ? null : Timestamp.fromDate(createdAt!),
    };
  }
}

DateTime? _asDateTime(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}
