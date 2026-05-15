import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/day_entry.dart';
import 'storage_service.dart';

/// Handles all communication with Firestore.
///
/// Architecture:
/// - Hive (local) is the primary source of truth for reads — instant, offline.
/// - Firestore is the cloud backup — written to in the background after every
///   local save, and pulled down when the user first logs in on a new device.
class CloudSyncService {
  CloudSyncService._();
  static final CloudSyncService instance = CloudSyncService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ── Helpers ───────────────────────────────────────────────────────────────

  String? get _uid => _auth.currentUser?.uid;

  /// Returns a reference to the user's entries sub-collection.
  CollectionReference<Map<String, dynamic>>? get _entriesRef {
    final uid = _uid;
    if (uid == null) return null;
    return _db.collection('users').doc(uid).collection('entries');
  }

  static String _keyForDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  // ── Write ─────────────────────────────────────────────────────────────────

  /// Saves a single entry to Firestore. Called in the background after local save.
  Future<void> syncEntry(DayEntry entry) async {
    final ref = _entriesRef;
    if (ref == null) return; // not logged in, skip

    final key = _keyForDate(entry.date);
    await ref.doc(key).set({
      'date': entry.date.toIso8601String(),
      'moodIndex': entry.moodIndex,
      'emoji': entry.emoji,
    });
  }

  // ── Read / Pull ───────────────────────────────────────────────────────────

  /// Downloads all cloud entries for a given month and merges them into Hive.
  /// Call this once on login or on the Monthly Wrapped screen to refresh data.
  Future<void> pullMonthEntries(int year, int month) async {
    final ref = _entriesRef;
    if (ref == null) return;

    // Build the date range strings for querying
    final start = '$year-${month.toString().padLeft(2, '0')}-01';
    final end =
        '$year-${month.toString().padLeft(2, '0')}-${DateTime(year, month + 1, 0).day}';

    try {
      final snapshot = await ref
          .where(FieldPath.documentId, isGreaterThanOrEqualTo: start)
          .where(FieldPath.documentId, isLessThanOrEqualTo: end)
          .get();

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final entry = DayEntry(
          date: DateTime.parse(data['date'] as String),
          moodIndex: data['moodIndex'] as int,
          emoji: data['emoji'] as String,
        );

        // Merge into Hive only if not already present locally
        if (StorageService.getEntry(entry.date) == null) {
          await StorageService.saveEntry(entry);
        }
      }
    } catch (e) {
      // Silently fail — the app still works with local data
      // ignore: avoid_print
      print('[CloudSync] Failed to pull month entries: $e');
    }
  }

  /// Pulls all of the user's cloud data into Hive when they log in for the
  /// first time on a new device.
  Future<void> pullAllEntries() async {
    final ref = _entriesRef;
    if (ref == null) return;

    try {
      final snapshot = await ref.get();

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final entry = DayEntry(
          date: DateTime.parse(data['date'] as String),
          moodIndex: data['moodIndex'] as int,
          emoji: data['emoji'] as String,
        );

        // Merge into Hive
        if (StorageService.getEntry(entry.date) == null) {
          await StorageService.saveEntry(entry);
        }
      }
    } catch (e) {
      // ignore: avoid_print
      print('[CloudSync] Failed to pull all entries: $e');
    }
  }
}
