import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/pixel_model.dart';

/// Central Firestore repository for PixelDay.
///
/// Implements the Repository Pattern — all Firestore interactions flow
/// through this class. The UI and screens never import [FirebaseFirestore]
/// directly; they call [DatabaseService.instance] instead.
///
/// Collection layout:
///   users/{uid}                → [UserModel]
///   pixels/{auto-id}           → [PixelModel]  (queried by uid field)
class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Collection References ─────────────────────────────────────────────────

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  CollectionReference<Map<String, dynamic>> get _pixels =>
      _db.collection('pixels');

  // ═══════════════════════════════════════════════════════════════════════════
  // USER OPERATIONS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Creates or merges the user document in Firestore on every login.
  ///
  /// Using [SetOptions(merge: true)] ensures we never overwrite fields
  /// (e.g., a custom photoUrl) that were set after the initial registration.
  ///
  /// Example call:
  /// ```dart
  /// await DatabaseService.instance.saveUser(
  ///   UserModel(uid: user.uid, displayName: user.displayName ?? '', email: user.email ?? ''),
  /// );
  /// ```
  Future<void> saveUser(UserModel user) async {
    try {
      await _users.doc(user.uid).set(
        {
          ...user.toJson(),
          'lastLogin': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } on FirebaseException catch (e) {
      throw Exception(
          '[DatabaseService.saveUser] Firebase error (${e.code}): ${e.message}');
    } catch (e) {
      throw Exception('[DatabaseService.saveUser] Unexpected error: $e');
    }
  }

  /// Fetches the [UserModel] for the given [uid].
  ///
  /// Returns `null` if the document does not exist yet.
  Future<UserModel?> getUser(String uid) async {
    try {
      final doc = await _users.doc(uid).get();
      if (!doc.exists || doc.data() == null) return null;
      return UserModel.fromDocument(doc);
    } on FirebaseException catch (e) {
      throw Exception(
          '[DatabaseService.getUser] Firebase error (${e.code}): ${e.message}');
    } catch (e) {
      throw Exception('[DatabaseService.getUser] Unexpected error: $e');
    }
  }

  /// Updates only the [photoUrl] field on the user document.
  ///
  /// Called after [StorageService.uploadProfilePicture] returns a URL.
  Future<void> updateUserProfilePicture(
      String uid, String newPhotoUrl) async {
    try {
      await _users.doc(uid).update({'photoUrl': newPhotoUrl});
    } on FirebaseException catch (e) {
      throw Exception(
          '[DatabaseService.updateUserProfilePicture] Firebase error (${e.code}): ${e.message}');
    } catch (e) {
      throw Exception(
          '[DatabaseService.updateUserProfilePicture] Unexpected error: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PIXEL (JOURNAL ENTRY) OPERATIONS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Writes a new pixel entry to the 'pixels' Firestore collection.
  ///
  /// [content] is the user's optional text note.
  /// [moodIndex] and [emoji] are required and sourced from the bottom sheet.
  ///
  /// [FieldValue.serverTimestamp()] is used so the sort order is always
  /// consistent with server time, not the client's clock.
  Future<DocumentReference<Map<String, dynamic>>> addPixel({
    required String uid,
    required String content,
    required int moodIndex,
    required String emoji,
    required String date,
    String displayName = '',
  }) async {
    try {
      final ref = await _pixels.add({
        'uid': uid,
        'displayName': displayName,
        'note': content,
        'moodIndex': moodIndex,
        'emoji': emoji,
        'date': date,
        'timestamp': FieldValue.serverTimestamp(),
      });
      return ref;
    } on FirebaseException catch (e) {
      throw Exception(
          '[DatabaseService.addPixel] Firebase error (${e.code}): ${e.message}');
    } catch (e) {
      throw Exception('[DatabaseService.addPixel] Unexpected error: $e');
    }
  }

  /// Returns a real-time [Stream] of the current user's pixel entries,
  /// ordered by server timestamp descending (newest first).
  ///
  /// The stream is kept alive for as long as the caller holds the
  /// subscription. Cancel it in [State.dispose] to avoid memory leaks.
  ///
  /// Usage with StreamBuilder:
  /// ```dart
  /// StreamBuilder<List<PixelModel>>(
  ///   stream: DatabaseService.instance.getPixelsStream(uid),
  ///   builder: (context, snapshot) { ... },
  /// )
  /// ```
  Stream<List<PixelModel>> getPixelsStream(String uid) {
    return _pixels
        .where('uid', isEqualTo: uid)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => PixelModel.fromDocument(doc))
            .toList())
        .handleError((Object e) {
      // Log and re-emit an empty list so the UI doesn't crash
      // ignore: avoid_print
      print('[DatabaseService.getPixelsStream] Error: $e');
      return <PixelModel>[];
    });
  }

  /// Returns a real-time [Stream] of pixel entries for a specific date key.
  ///
  /// Useful for checking if today has already been logged.
  Stream<List<PixelModel>> getPixelsForDateStream(
      String uid, String dateKey) {
    return _pixels
        .where('uid', isEqualTo: uid)
        .where('date', isEqualTo: dateKey)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => PixelModel.fromDocument(doc))
            .toList());
  }

  /// Deletes a pixel document by its Firestore document ID.
  ///
  /// The [docId] is available on every [PixelModel.id].
  Future<void> deletePixel(String docId) async {
    try {
      await _pixels.doc(docId).delete();
    } on FirebaseException catch (e) {
      throw Exception(
          '[DatabaseService.deletePixel] Firebase error (${e.code}): ${e.message}');
    } catch (e) {
      throw Exception(
          '[DatabaseService.deletePixel] Unexpected error: $e');
    }
  }

  /// Updates the [content] (note) of an existing pixel document.
  Future<void> updatePixelNote(String docId, String newContent) async {
    try {
      await _pixels.doc(docId).update({'note': newContent});
    } on FirebaseException catch (e) {
      throw Exception(
          '[DatabaseService.updatePixelNote] Firebase error (${e.code}): ${e.message}');
    } catch (e) {
      throw Exception(
          '[DatabaseService.updatePixelNote] Unexpected error: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // AGGREGATION HELPERS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Returns the count of logged pixels for a given month.
  ///
  /// Uses Firestore [AggregateQuery] (count only) to avoid reading full
  /// document data — efficient for dashboard stats.
  Future<int> getMonthPixelCount(
      String uid, int year, int month) async {
    try {
      final start =
          '$year-${month.toString().padLeft(2, '0')}-01';
      final end =
          '$year-${month.toString().padLeft(2, '0')}-${DateTime(year, month + 1, 0).day}';

      final result = await _pixels
          .where('uid', isEqualTo: uid)
          .where('date', isGreaterThanOrEqualTo: start)
          .where('date', isLessThanOrEqualTo: end)
          .count()
          .get();

      return result.count ?? 0;
    } on FirebaseException catch (e) {
      throw Exception(
          '[DatabaseService.getMonthPixelCount] Firebase error (${e.code}): ${e.message}');
    } catch (e) {
      throw Exception(
          '[DatabaseService.getMonthPixelCount] Unexpected error: $e');
    }
  }
}
