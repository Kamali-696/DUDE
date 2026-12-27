import 'package:drift/drift.dart';

/// Academic subjects tracked across Timetable, Attendance, and Notes.
///
/// A `null` [attendanceThreshold] means "follow the global Settings default".
/// Any non-null value (including an explicit `75.0`) overrides the global
/// threshold for this subject.
///
/// Prefer archiving (`isArchived = true`) over permanent deletion so past
/// attendance records and notes remain intact.
class Subjects extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text()();

  TextColumn get code => text().nullable()();

  RealColumn get attendanceThreshold => real().nullable()();

  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  @override
  List<String> get customConstraints => const [
    'CHECK (length(trim(name)) > 0)',
    'CHECK (attendance_threshold IS NULL OR '
        '(attendance_threshold >= 0 AND attendance_threshold <= 100))',
  ];
}
