import 'package:drift/drift.dart';

import 'subjects_table.dart';
import 'timetable_entries_table.dart';

/// One-off overrides for a specific calendar date without mutating the
/// recurring weekly [TimetableEntries] template.
///
/// Supports:
/// - `substitute`: replaces the scheduled subject on [date]
/// - `extra`: adds a class not present in the recurring timetable
/// - `rescheduled`: moves or adjusts the time of a scheduled class on [date]
/// - `cancelled`: marks a scheduled class cancelled on [date]
class TimetableExceptions extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// ISO-8601 calendar date string (`YYYY-MM-DD`).
  TextColumn get date => text()();

  TextColumn get exceptionType => text()();

  /// Original weekly slot being modified/cancelled (null for `extra` classes).
  IntColumn get timetableEntryId => integer().nullable().references(
    TimetableEntries,
    #id,
    onDelete: KeyAction.restrict,
  )();

  /// Replacement or extra subject taught (null when `cancelled`).
  IntColumn get subjectId => integer().nullable().references(
    Subjects,
    #id,
    onDelete: KeyAction.restrict,
  )();

  IntColumn get startTimeMinutes => integer().nullable()();

  IntColumn get endTimeMinutes => integer().nullable()();

  BoolColumn get isLab => boolean().withDefault(const Constant(false))();

  TextColumn get reason => text().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => const [
    'CHECK (length(date) = 10)',
    "CHECK (exception_type IN ('substitute', 'extra', 'rescheduled', 'cancelled'))",
    'CHECK (start_time_minutes IS NULL OR '
        '(start_time_minutes >= 0 AND start_time_minutes < 1440))',
    'CHECK (end_time_minutes IS NULL OR '
        '(end_time_minutes > 0 AND end_time_minutes <= 1440))',
    'CHECK (start_time_minutes IS NULL OR end_time_minutes IS NULL OR '
        'end_time_minutes > start_time_minutes)',
    // Extra classes must specify which subject was taught.
    "CHECK (exception_type != 'extra' OR subject_id IS NOT NULL)",
  ];
}
