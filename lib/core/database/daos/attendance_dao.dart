import 'package:drift/drift.dart';

import '../app_database.dart';
import '../database_constants.dart';
import '../tables/attendance_records_table.dart';
import '../tables/timetable_exceptions_table.dart';

part 'attendance_dao.g.dart';

/// Aggregated attendance totals for a subject.
///
/// Only `present` and `absent` count toward [conducted]. Both `pending` and
/// `cancelled` classes are intentionally excluded from percentage math.
class AttendanceSummary {
  const AttendanceSummary({
    required this.present,
    required this.absent,
    required this.cancelled,
    required this.pending,
  });

  final int present;
  final int absent;
  final int cancelled;
  final int pending;

  int get conducted => present + absent;

  /// Returns `null` when zero classes have been conducted yet.
  double? get percentage => conducted == 0 ? null : (present / conducted) * 100;
}

/// Data Access Object for historical [AttendanceRecords].
@DriftAccessor(tables: [AttendanceRecords, TimetableExceptions])
class AttendanceDao extends DatabaseAccessor<AppDatabase>
    with _$AttendanceDaoMixin {
  AttendanceDao(super.db);

  Future<int> insertRecord(AttendanceRecordsCompanion record) {
    return into(attendanceRecords).insert(record);
  }

  Future<AttendanceRecord?> getRecordById(int id) {
    return (select(attendanceRecords)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<List<AttendanceRecord>> getRecordsForSubject(int subjectId) {
    return (select(attendanceRecords)
          ..where((t) => t.subjectId.equals(subjectId))
          ..orderBy([(t) => OrderingTerm.desc(t.date)]))
        .get();
  }

  Future<List<AttendanceRecord>> getRecordsForDate(String isoDate) {
    return (select(attendanceRecords)
          ..where((t) => t.date.equals(isoDate))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  Stream<List<AttendanceRecord>> watchRecordsForDate(String isoDate) {
    return (select(attendanceRecords)
          ..where((t) => t.date.equals(isoDate))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .watch();
  }

  Stream<List<AttendanceRecord>> watchAllRecords() {
    return (select(attendanceRecords)
          ..orderBy([(t) => OrderingTerm.desc(t.date)]))
        .watch();
  }

  Future<int> updateStatus(
    int recordId,
    String status, {
    String? remarks,
  }) {
    return (update(attendanceRecords)..where((t) => t.id.equals(recordId)))
        .write(
          AttendanceRecordsCompanion(
            status: Value(status),
            remarks: remarks == null ? const Value.absent() : Value(remarks),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }

  Future<int> deleteRecordById(int id) {
    return (delete(attendanceRecords)..where((t) => t.id.equals(id))).go();
  }

  /// Atomically records a one-off timetable exception (e.g., substitute or
  /// extra class) together with its corresponding attendance record.
  ///
  /// If inserting the attendance record fails validation or violates a
  /// constraint, the exception insert is rolled back automatically.
  Future<int> recordWithException({
    required TimetableExceptionsCompanion exception,
    required AttendanceRecordsCompanion attendance,
  }) {
    return transaction(() async {
      final exceptionId = await into(timetableExceptions).insert(exception);
      return into(attendanceRecords).insert(
        attendance.copyWith(timetableExceptionId: Value(exceptionId)),
      );
    });
  }

  /// Computes attendance totals for [subjectId] excluding `cancelled` and
  /// `pending` records from the conducted denominator.
  Future<AttendanceSummary> getSummaryForSubject(int subjectId) async {
    final rows = await getRecordsForSubject(subjectId);
    var present = 0;
    var absent = 0;
    var cancelled = 0;
    var pending = 0;

    for (final row in rows) {
      switch (row.status) {
        case AttendanceStatus.present:
          present++;
        case AttendanceStatus.absent:
          absent++;
        case AttendanceStatus.cancelled:
          cancelled++;
        case AttendanceStatus.pending:
          pending++;
      }
    }

    return AttendanceSummary(
      present: present,
      absent: absent,
      cancelled: cancelled,
      pending: pending,
    );
  }
}
