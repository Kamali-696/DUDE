import 'package:drift/drift.dart';

import 'subjects_table.dart';
import 'timetable_entries_table.dart';
import 'timetable_exceptions_table.dart';

/// Historical record of attendance for a single class or lab session.
///
/// Design rules:
/// - [subjectId] always points to the **actual subject taught** (handles
///   substitute classes without editing the weekly timetable).
/// - Each row represents **one attendance unit** (one complete lab = 1 unit).
/// - Unmarked classes remain `pending` (either no row yet or explicit
///   `pending` status) and never convert automatically to `absent`.
/// - Both `pending` and `cancelled` rows are excluded from percentage math.
class AttendanceRecords extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get subjectId =>
      integer().references(Subjects, #id, onDelete: KeyAction.restrict)();

  /// ISO-8601 calendar date string (`YYYY-MM-DD`).
  TextColumn get date => text()();

  TextColumn get status => text().withDefault(const Constant('pending'))();

  IntColumn get timetableEntryId => integer().nullable().references(
    TimetableEntries,
    #id,
    onDelete: KeyAction.restrict,
  )();

  IntColumn get timetableExceptionId => integer().nullable().references(
    TimetableExceptions,
    #id,
    onDelete: KeyAction.restrict,
  )();

  TextColumn get remarks => text().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => const [
    'CHECK (length(date) = 10)',
    "CHECK (status IN ('pending', 'present', 'absent', 'cancelled'))",
    // Prevents accidentally marking the exact same weekly slot twice on one day
    // while still allowing multiple extra classes (NULL timetable_entry_id).
    'UNIQUE (timetable_entry_id, date)',
  ];
}
