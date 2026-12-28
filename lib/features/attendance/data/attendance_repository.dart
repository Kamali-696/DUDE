import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/attendance_dao.dart';
import '../../../core/database/database_constants.dart';
import '../../schedule/data/schedule_repository.dart';

/// User-friendly error thrown by [AttendanceRepository].
class AttendanceValidationException implements Exception {
  const AttendanceValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Attendance statistics for a single [Subject].
class SubjectAttendanceStats {
  SubjectAttendanceStats({
    required this.subject,
    required this.summary,
    double? effectiveThreshold,
  }) : effectiveThreshold =
           effectiveThreshold ?? subject.attendanceThreshold ?? 75.0;

  final Subject subject;
  final AttendanceSummary summary;

  /// Effective minimum threshold applied (`subject.attendanceThreshold` when
  /// explicitly set, including an explicit `75%`, else the global Settings
  /// threshold).
  final double effectiveThreshold;

  double? get percentage => summary.percentage;

  /// Returns `null` when no classes have been conducted yet.
  bool? get meetsThreshold {
    final pct = percentage;
    if (pct == null) return null;
    return pct >= effectiveThreshold;
  }
}

/// Combined overall and per-subject attendance statistics.
class OverallAttendanceStats {
  const OverallAttendanceStats({
    required this.overall,
    required this.bySubject,
    this.defaultThreshold = 75.0,
  });

  final AttendanceSummary overall;
  final List<SubjectAttendanceStats> bySubject;
  final double defaultThreshold;

  /// Returns `null` when zero classes have been conducted yet.
  bool? get meetsThreshold {
    final pct = overall.percentage;
    if (pct == null) return null;
    return pct >= defaultThreshold;
  }
}

/// Coordinates attendance marking, updates, and percentage calculations using
/// the effective daily schedule from [ScheduleRepository].
class AttendanceRepository {
  AttendanceRepository(this._db);

  final AppDatabase _db;

  Stream<List<AttendanceRecord>> watchAllRecords() {
    return _db.attendanceDao.watchAllRecords();
  }

  Stream<List<AttendanceRecord>> watchRecordsForDate(String isoDate) {
    return _db.attendanceDao.watchRecordsForDate(isoDate);
  }

  /// Finds the existing attendance row matching an [EffectiveClassSession] on
  /// [isoDate] (requires both `date` and `timetableEntryId` / `exceptionId`
  /// so recurring periods on different weeks never collide).
  static AttendanceRecord? findRecordForSession(
    List<AttendanceRecord> records,
    EffectiveClassSession session, {
    required String isoDate,
  }) {
    if (session.timetableEntryId != null) {
      for (final r in records) {
        if (r.date == isoDate &&
            r.timetableEntryId == session.timetableEntryId) {
          return r;
        }
      }
      return null;
    }
    if (session.exceptionId != null) {
      for (final r in records) {
        if (r.date == isoDate &&
            r.timetableExceptionId == session.exceptionId) {
          return r;
        }
      }
    }
    return null;
  }

  /// Marks or updates attendance for [session] on [date].
  ///
  /// Each call records **one attendance unit** (theory or lab). Stores the
  /// actual subject taught (`session.subjectId`) so substitute classes never
  /// skew the replaced subject's attendance percentage.
  Future<int> markAttendance({
    required DateTime date,
    required EffectiveClassSession session,
    required String status,
    String? remarks,
  }) async {
    if (!AttendanceStatus.all.contains(status)) {
      throw AttendanceValidationException('Invalid attendance status: $status');
    }

    final isoDate = ScheduleRepository.toIsoDate(date);
    final dayRecords = await _db.attendanceDao.getRecordsForDate(isoDate);
    final existing = findRecordForSession(
      dayRecords,
      session,
      isoDate: isoDate,
    );
    final cleanRemarks = remarks?.trim();

    if (existing != null) {
      await (_db.update(
        _db.attendanceRecords,
      )..where((t) => t.id.equals(existing.id))).write(
        AttendanceRecordsCompanion(
          subjectId: Value(session.subjectId),
          status: Value(status),
          timetableExceptionId: Value(session.exceptionId),
          remarks: cleanRemarks == null
              ? const Value.absent()
              : Value(cleanRemarks.isEmpty ? null : cleanRemarks),
          updatedAt: Value(DateTime.now()),
        ),
      );
      return existing.id;
    }

    return _db.attendanceDao.insertRecord(
      AttendanceRecordsCompanion.insert(
        subjectId: session.subjectId,
        date: isoDate,
        status: Value(status),
        timetableEntryId: session.timetableEntryId == null
            ? const Value.absent()
            : Value(session.timetableEntryId),
        timetableExceptionId: session.exceptionId == null
            ? const Value.absent()
            : Value(session.exceptionId),
        remarks: (cleanRemarks == null || cleanRemarks.isEmpty)
            ? const Value.absent()
            : Value(cleanRemarks),
      ),
    );
  }

  /// Removes the mark for [session] on [date], returning it to pending.
  Future<void> clearAttendance({
    required DateTime date,
    required EffectiveClassSession session,
  }) async {
    final isoDate = ScheduleRepository.toIsoDate(date);
    final existing = findRecordForSession(
      await _db.attendanceDao.getRecordsForDate(isoDate),
      session,
      isoDate: isoDate,
    );
    if (existing != null) {
      await _db.attendanceDao.deleteRecordById(existing.id);
    }
  }

  /// Pure calculation helper computing overall and per-subject stats.
  ///
  /// Excludes `cancelled` and `pending` records from percentage denominators.
  /// Includes active subjects plus archived subjects that have history.
  static OverallAttendanceStats computeStats({
    required List<Subject> subjects,
    required List<AttendanceRecord> records,
    double defaultThreshold = 75.0,
  }) {
    var totalPresent = 0;
    var totalAbsent = 0;
    var totalCancelled = 0;
    var totalPending = 0;

    final countsBySubject = <int, List<int>>{};

    for (final record in records) {
      final bucket = countsBySubject.putIfAbsent(
        record.subjectId,
        () => [0, 0, 0, 0],
      );
      switch (record.status) {
        case AttendanceStatus.present:
          totalPresent++;
          bucket[0]++;
        case AttendanceStatus.absent:
          totalAbsent++;
          bucket[1]++;
        case AttendanceStatus.cancelled:
          totalCancelled++;
          bucket[2]++;
        case AttendanceStatus.pending:
          totalPending++;
          bucket[3]++;
      }
    }

    final subjectStats = <SubjectAttendanceStats>[];
    for (final subject in subjects) {
      final counts = countsBySubject[subject.id];
      final hasHistory = counts != null;
      if (subject.isArchived && !hasHistory) continue;

      final effectiveThreshold =
          subject.attendanceThreshold ?? defaultThreshold;
      subjectStats.add(
        SubjectAttendanceStats(
          subject: subject,
          effectiveThreshold: effectiveThreshold,
          summary: AttendanceSummary(
            present: counts?[0] ?? 0,
            absent: counts?[1] ?? 0,
            cancelled: counts?[2] ?? 0,
            pending: counts?[3] ?? 0,
          ),
        ),
      );
    }

    return OverallAttendanceStats(
      overall: AttendanceSummary(
        present: totalPresent,
        absent: totalAbsent,
        cancelled: totalCancelled,
        pending: totalPending,
      ),
      bySubject: subjectStats,
      defaultThreshold: defaultThreshold,
    );
  }
}
