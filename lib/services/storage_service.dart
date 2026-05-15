import 'package:hive_flutter/hive_flutter.dart';
import '../models/day_entry.dart';
import 'cloud_sync_service.dart';

class StorageService {
  static const String _entriesBoxName = 'entries';
  static const String _settingsBoxName = 'settings';
  static const String _activePaletteKey = 'activePaletteId';

  static Box<DayEntry> get _entriesBox => Hive.box<DayEntry>(_entriesBoxName);
  static Box get _settingsBox => Hive.box(_settingsBoxName);

  static Future<void> init() async {
    await Hive.openBox<DayEntry>(_entriesBoxName);
    await Hive.openBox(_settingsBoxName);
  }

  // ── Key helpers ──────────────────────────────────────────────────────────

  static String _keyForDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  // ── Entry CRUD ───────────────────────────────────────────────────────────

  /// Saves locally to Hive first (instant), then syncs to Firestore in background.
  static Future<void> saveEntry(DayEntry entry) async {
    await _entriesBox.put(_keyForDate(entry.date), entry);
    // Fire-and-forget cloud sync — doesn't block the UI
    CloudSyncService.instance.syncEntry(entry);
  }

  static DayEntry? getEntry(DateTime date) {
    return _entriesBox.get(_keyForDate(date));
  }

  static bool hasEntryToday() {
    return getEntry(DateTime.now()) != null;
  }

  static List<DayEntry> getAllEntriesForMonth(int year, int month) {
    final lastDay = DateTime(year, month + 1, 0).day;
    final List<DayEntry> result = [];
    for (int day = 1; day <= lastDay; day++) {
      final entry = getEntry(DateTime(year, month, day));
      if (entry != null) result.add(entry);
    }
    return result;
  }

  // ── Palette Settings ─────────────────────────────────────────────────────

  static String getActivePaletteId() {
    return _settingsBox.get(_activePaletteKey, defaultValue: 'default') as String;
  }

  static Future<void> saveActivePaletteId(String id) async {
    await _settingsBox.put(_activePaletteKey, id);
  }
}
