import 'package:drift/drift.dart';

import 'subjects_table.dart';

/// Recurring weekly timetable slots.
///
/// Days follow Dart's `DateTime.weekday` convention (1 = Monday ... 7 = Sunday).
/// Times are stored as minutes since midnight (e.g., 09:00 = 540, 10:30 = 630)
/// so sorting and overlap checks stay integer-based and timezone-safe.
class TimetableEntries extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get dayOfWeek => integer()();

  IntColumn get subjectId =>
      integer().references(Subjects, #id, onDelete: KeyAction.restrict)();

  IntColumn get startTimeMinutes => integer()();

  IntColumn get endTimeMinutes => integer()();

  BoolColumn get isLab => boolean().withDefault(const Constant(false))();

  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  @override
  List<String> get customConstraints => [
    'CHECK (day_of_week >= 1 AND day_of_week <= 7)',
    'CHECK (start_time_minutes >= 0 AND start_time_minutes < 1440)',
    'CHECK (end_time_minutes > 0 AND end_time_minutes <= 1440)',
    'CHECK (end_time_minutes > start_time_minutes)',
  ];
}
