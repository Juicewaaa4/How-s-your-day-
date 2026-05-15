import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a single daily pixel log entry in PixelDay.
///
/// Each document in the Firestore 'pixels' collection maps to one [PixelModel].
/// The [id] is the Firestore document ID, used for deletion and deduplication.
class PixelModel {
  /// Firestore document ID — assigned by Firestore on creation.
  final String id;

  /// The UID of the user who created this entry.
  final String uid;

  /// Optional free-text note the user wrote about their day.
  final String content;

  /// Mood index into the user's active palette (0–5).
  final int moodIndex;

  /// The emoji representing the main activity for the day.
  final String emoji;

  /// The YYYY-MM-DD date key, used for local deduplication.
  final String date;

  /// Server-side creation timestamp — the authoritative sort key.
  final DateTime? createdAt;

  const PixelModel({
    required this.id,
    required this.uid,
    required this.content,
    required this.moodIndex,
    required this.emoji,
    required this.date,
    this.createdAt,
  });

  // ── Factory Constructors ──────────────────────────────────────────────────

  /// Deserializes a raw Firestore [Map] into a [PixelModel].
  /// Requires the document [id] to be passed separately.
  factory PixelModel.fromJson(String id, Map<String, dynamic> json) {
    return PixelModel(
      id: id,
      uid: json['uid'] as String? ?? '',
      content: json['note'] as String? ?? '',
      moodIndex: json['moodIndex'] as int? ?? 0,
      emoji: json['emoji'] as String? ?? '😶',
      date: json['date'] as String? ?? '',
      createdAt: json['timestamp'] is Timestamp
          ? (json['timestamp'] as Timestamp).toDate()
          : null,
    );
  }

  /// Convenience factory to build from a Firestore [QueryDocumentSnapshot].
  factory PixelModel.fromDocument(
      QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    return PixelModel.fromJson(doc.id, doc.data());
  }

  // ── Serialization ─────────────────────────────────────────────────────────

  /// Serializes to a [Map] ready for Firestore writes.
  ///
  /// [createdAt] / [timestamp] is intentionally excluded — callers must
  /// pass [FieldValue.serverTimestamp()] directly at write time via
  /// [DatabaseService.addPixel].
  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'note': content,
      'moodIndex': moodIndex,
      'emoji': emoji,
      'date': date,
    };
  }

  // ── Utilities ─────────────────────────────────────────────────────────────

  PixelModel copyWith({
    String? id,
    String? uid,
    String? content,
    int? moodIndex,
    String? emoji,
    String? date,
    DateTime? createdAt,
  }) {
    return PixelModel(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      content: content ?? this.content,
      moodIndex: moodIndex ?? this.moodIndex,
      emoji: emoji ?? this.emoji,
      date: date ?? this.date,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() =>
      'PixelModel(id: $id, uid: $uid, date: $date, emoji: $emoji)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PixelModel &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
