import 'package:hive/hive.dart';

part 'day_entry.g.dart';

@HiveType(typeId: 0)
class DayEntry extends HiveObject {
  @HiveField(0)
  DateTime date;

  /// Index into the active palette's color list (0..5)
  @HiveField(1)
  int moodIndex;

  @HiveField(2)
  String emoji;

  DayEntry({
    required this.date,
    required this.moodIndex,
    required this.emoji,
  });
}
