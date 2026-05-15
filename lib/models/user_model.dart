import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents an authenticated user in PixelDay.
///
/// This model is the canonical source of truth for user data —
/// it is persisted to Firestore on every login and read back
/// on the Profile screen.
class UserModel {
  /// Firebase Auth UID — used as the Firestore document ID.
  final String uid;

  /// Full display name (sourced from Google or manually set).
  final String displayName;

  /// Verified email address.
  final String email;

  /// URL to the profile photo (Google or Firebase Storage).
  final String? photoUrl;

  /// Server-side timestamp of the last successful sign-in.
  final DateTime? lastLogin;

  const UserModel({
    required this.uid,
    required this.displayName,
    required this.email,
    this.photoUrl,
    this.lastLogin,
  });

  // ── Factory Constructors ──────────────────────────────────────────────────

  /// Deserializes a Firestore document snapshot into a [UserModel].
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      uid: json['uid'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      photoUrl: json['photoUrl'] as String?,
      lastLogin: json['lastLogin'] is Timestamp
          ? (json['lastLogin'] as Timestamp).toDate()
          : null,
    );
  }

  /// Convenience factory to create a [UserModel] from a [DocumentSnapshot].
  factory UserModel.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    return UserModel.fromJson(doc.data() ?? {});
  }

  // ── Serialization ─────────────────────────────────────────────────────────

  /// Serializes to a [Map] suitable for Firestore writes.
  ///
  /// Note: [lastLogin] is intentionally NOT serialized here because
  /// [DatabaseService.saveUser] uses [FieldValue.serverTimestamp()] instead.
  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'displayName': displayName,
      'email': email,
      'photoUrl': photoUrl ?? '',
    };
  }

  // ── Utilities ─────────────────────────────────────────────────────────────

  /// Returns a copy of this model with the provided fields overridden.
  UserModel copyWith({
    String? uid,
    String? displayName,
    String? email,
    String? photoUrl,
    DateTime? lastLogin,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      lastLogin: lastLogin ?? this.lastLogin,
    );
  }

  @override
  String toString() =>
      'UserModel(uid: $uid, displayName: $displayName, email: $email)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserModel &&
          runtimeType == other.runtimeType &&
          uid == other.uid;

  @override
  int get hashCode => uid.hashCode;
}
