import 'package:drift/drift.dart';

/// Academic subjects tracked across Timetable, Attendance, and Notes.
///
/// Prefer archiving (`isArchived = true`) over permanent deletion so past
/// attendance records and notes remain intact.
class Subjects extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text()();

  TextColumn get code => text().nullable()();

  RealColumn get attendanceThreshold =>
      real().withDefault(const Constant(75.0))();

  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(name)) > 0)',
    'CHECK (attendance_threshold >= 0 AND attendance_threshold <= 100)',
  ];
}
