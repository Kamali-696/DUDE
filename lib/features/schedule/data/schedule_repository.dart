import 'package:drift/drift.dart';
import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:drift/native.dart' show SqliteException;

import '../../../core/database/app_database.dart';
import '../../../core/database/database_constants.dart';
import 'holidays.dart';

/// User-friendly validation error thrown by [ScheduleRepository].
class ScheduleValidationException implements Exception {
  const ScheduleValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Outcome of deleting a recurring timetable period.
enum DeletePeriodOutcome {
  /// Period had no historical references and was permanently removed.
  deleted,

  /// Period is referenced by attendance/exceptions, so it was deactivated
  /// instead to preserve historical data.
  deactivated,
}

/// Represents a single class session that actually occurs on a specific date
/// after applying one-off [TimetableException]s to the recurring weekly plan.
class EffectiveClassSession {
  const EffectiveClassSession({
    required this.subjectId,
    required this.startTimeMinutes,
    required this.endTimeMinutes,
    required this.isLab,
    required this.sourceType,
    this.timetableEntryId,
    this.exceptionId,
    this.reason,
  });

  final int subjectId;
  final int startTimeMinutes;
  final int endTimeMinutes;
  final bool isLab;

  /// `'regular'`, `'substitute'`, `'rescheduled'`, or `'extra'`.
  final String sourceType;

  final int? timetableEntryId;
  final int? exceptionId;
  final String? reason;
}

/// Coordinates Subject, recurring Timetable, and Timetable Exception operations
/// with domain validation, archived-subject guards, and effective overlap checks.
class ScheduleRepository {
  ScheduleRepository(this._db);

  final AppDatabase _db;

  // --- Formatting helpers ---

  static String formatMinutes(int totalMinutes) {
    final hour24 = totalMinutes ~/ 60;
    final minute = totalMinutes % 60;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final minStr = minute.toString().padLeft(2, '0');
    return '$hour12:$minStr $period';
  }

  static String toIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  // --- Subjects ---

  Stream<List<Subject>> watchSubjects({bool includeArchived = false}) {
    return _db.subjectsDao.watchSubjects(includeArchived: includeArchived);
  }

  Future<List<Subject>> getSubjects({bool includeArchived = false}) {
    return _db.subjectsDao.getAllSubjects(includeArchived: includeArchived);
  }

  Future<int> createSubject({
    required String name,
    String? code,
    double? attendanceThreshold,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw const ScheduleValidationException('Subject name cannot be empty.');
    }
    if (attendanceThreshold != null &&
        (attendanceThreshold < 0 || attendanceThreshold > 100)) {
      throw const ScheduleValidationException(
        'Attendance threshold must be between 0% and 100%.',
      );
    }

    final cleanCode = code?.trim();
    return _db.subjectsDao.insertSubject(
      SubjectsCompanion.insert(
        name: cleanName,
        code: (cleanCode == null || cleanCode.isEmpty)
            ? const Value.absent()
            : Value(cleanCode),
        attendanceThreshold: Value(attendanceThreshold),
      ),
    );
  }

  Future<void> updateSubject({
    required Subject existing,
    required String name,
    String? code,
    double? attendanceThreshold,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw const ScheduleValidationException('Subject name cannot be empty.');
    }
    if (attendanceThreshold != null &&
        (attendanceThreshold < 0 || attendanceThreshold > 100)) {
      throw const ScheduleValidationException(
        'Attendance threshold must be between 0% and 100%.',
      );
    }

    final cleanCode = code?.trim();
    await _db.subjectsDao.updateSubject(
      existing.copyWith(
        name: cleanName,
        code: Value(
          (cleanCode == null || cleanCode.isEmpty) ? null : cleanCode,
        ),
        attendanceThreshold: Value(attendanceThreshold),
      ),
    );
  }

  Future<void> setSubjectArchived(int id, {required bool archived}) async {
    await _db.subjectsDao.setArchived(id, archived: archived);
  }

  Future<void> _ensureActiveSubject(int subjectId) async {
    final subject = await _db.subjectsDao.getSubjectById(subjectId);
    if (subject == null) {
      throw const ScheduleValidationException(
        'Selected subject no longer exists.',
      );
    }
    if (subject.isArchived) {
      throw ScheduleValidationException(
        '"${subject.name}" is archived and cannot be assigned to new classes.',
      );
    }
  }

  // --- Recurring Weekly Timetable ---

  Stream<List<TimetableEntry>> watchEntriesForDay(int dayOfWeek) {
    return _db.timetableDao.watchEntriesForDay(dayOfWeek, activeOnly: true);
  }

  Stream<List<TimetableEntry>> watchAllActiveEntries() {
    return _db.timetableDao.watchAllEntries(activeOnly: true);
  }

  Future<int> createTimetableEntry({
    required int dayOfWeek,
    required int subjectId,
    required int startTimeMinutes,
    required int endTimeMinutes,
    bool isLab = false,
  }) async {
    await _ensureActiveSubject(subjectId);
    _validatePeriod(
      dayOfWeek: dayOfWeek,
      startTimeMinutes: startTimeMinutes,
      endTimeMinutes: endTimeMinutes,
    );
    await _ensureNoWeeklyOverlap(
      dayOfWeek: dayOfWeek,
      startTimeMinutes: startTimeMinutes,
      endTimeMinutes: endTimeMinutes,
    );

    return _db.timetableDao.insertEntry(
      TimetableEntriesCompanion.insert(
        dayOfWeek: dayOfWeek,
        subjectId: subjectId,
        startTimeMinutes: startTimeMinutes,
        endTimeMinutes: endTimeMinutes,
        isLab: Value(isLab),
      ),
    );
  }

  Future<void> updateTimetableEntry({
    required TimetableEntry existing,
    required int dayOfWeek,
    required int subjectId,
    required int startTimeMinutes,
    required int endTimeMinutes,
    required bool isLab,
  }) async {
    if (subjectId != existing.subjectId) {
      await _ensureActiveSubject(subjectId);
    }
    _validatePeriod(
      dayOfWeek: dayOfWeek,
      startTimeMinutes: startTimeMinutes,
      endTimeMinutes: endTimeMinutes,
    );
    await _ensureNoWeeklyOverlap(
      dayOfWeek: dayOfWeek,
      startTimeMinutes: startTimeMinutes,
      endTimeMinutes: endTimeMinutes,
      excludingEntryId: existing.id,
    );

    await _db.timetableDao.updateEntry(
      existing.copyWith(
        dayOfWeek: dayOfWeek,
        subjectId: subjectId,
        startTimeMinutes: startTimeMinutes,
        endTimeMinutes: endTimeMinutes,
        isLab: isLab,
      ),
    );
  }

  /// Deletes a period permanently when unreferenced, or deactivates it if
  /// attendance/exception history already points to it.
  Future<DeletePeriodOutcome> deleteTimetableEntry(int id) async {
    try {
      await _db.timetableDao.deleteEntryById(id);
      return DeletePeriodOutcome.deleted;
    } on Exception catch (error) {
      if (!_isConstraintError(error)) rethrow;
      await _db.timetableDao.setEntryActive(id, isActive: false);
      return DeletePeriodOutcome.deactivated;
    }
  }

  /// The database runs on a background isolate in the real app, where SQLite
  /// errors arrive wrapped in a [DriftRemoteException].
  static bool _isConstraintError(Object error) {
    final cause = error is DriftRemoteException ? error.remoteCause : error;
    const sqliteConstraint = 19;
    return cause is SqliteException && cause.resultCode == sqliteConstraint;
  }

  void _validatePeriod({
    required int dayOfWeek,
    required int startTimeMinutes,
    required int endTimeMinutes,
  }) {
    if (dayOfWeek < 1 || dayOfWeek > 7) {
      throw const ScheduleValidationException(
        'Day of week must be between Monday (1) and Sunday (7).',
      );
    }
    if (startTimeMinutes < 0 ||
        startTimeMinutes >= 1440 ||
        endTimeMinutes <= 0 ||
        endTimeMinutes > 1440) {
      throw const ScheduleValidationException(
        'Period times must stay within the same day.',
      );
    }
    if (endTimeMinutes <= startTimeMinutes) {
      throw const ScheduleValidationException(
        'End time must be after start time.',
      );
    }
  }

  Future<void> _ensureNoWeeklyOverlap({
    required int dayOfWeek,
    required int startTimeMinutes,
    required int endTimeMinutes,
    int? excludingEntryId,
  }) async {
    final existing = await _db.timetableDao.getEntriesForDay(
      dayOfWeek,
      activeOnly: true,
    );
    final subjects = await _db.subjectsDao.getAllSubjects(
      includeArchived: true,
    );
    final subjectNames = {for (final s in subjects) s.id: s.name};

    for (final entry in existing) {
      if (entry.id == excludingEntryId) continue;
      final overlaps =
          startTimeMinutes < entry.endTimeMinutes &&
          entry.startTimeMinutes < endTimeMinutes;
      if (overlaps) {
        final name = subjectNames[entry.subjectId] ?? 'another class';
        throw ScheduleValidationException(
          'Overlaps with $name (${formatMinutes(entry.startTimeMinutes)} '
          '– ${formatMinutes(entry.endTimeMinutes)}).',
        );
      }
    }
  }

  // --- Effective Schedule Calculation (Date-Specific) ---

  /// Builds the ordered list of sessions that actually take place on [date]
  /// after applying all exceptions without modifying recurring entries.
  Future<List<EffectiveClassSession>> getEffectiveScheduleForDate(
    DateTime date,
  ) async {
    final isoDate = toIsoDate(date);
    final recurring = await _recurringOn(date);
    final exceptions = await _db.timetableDao.getExceptionsForDate(isoDate);
    return buildEffectiveSchedule(recurring: recurring, exceptions: exceptions);
  }

  /// Weekly periods that run on [date]: none of them on a holiday.
  Future<List<TimetableEntry>> _recurringOn(DateTime date) async {
    final holidays = await HolidaysRepository(_db).load();
    if (holidays.isHoliday(date)) return const [];
    return _db.timetableDao.getEntriesForDay(date.weekday, activeOnly: true);
  }

  /// Pure helper combining recurring weekday entries and date exceptions into
  /// a deduplicated, start-time-ordered effective schedule.
  static List<EffectiveClassSession> buildEffectiveSchedule({
    required List<TimetableEntry> recurring,
    required List<TimetableException> exceptions,
    int? excludingExceptionId,
    int? excludingEntryId,
  }) {
    final byEntryId = <int, TimetableException>{};
    final extras = <TimetableException>[];

    for (final ex in exceptions) {
      if (ex.id == excludingExceptionId) continue;
      if (ex.exceptionType == TimetableExceptionType.extra) {
        extras.add(ex);
      } else if (ex.timetableEntryId != null) {
        byEntryId[ex.timetableEntryId!] = ex;
      }
    }

    final sessions = <EffectiveClassSession>[];

    for (final entry in recurring) {
      if (entry.id == excludingEntryId) continue;
      final ex = byEntryId[entry.id];
      if (ex == null) {
        sessions.add(
          EffectiveClassSession(
            subjectId: entry.subjectId,
            startTimeMinutes: entry.startTimeMinutes,
            endTimeMinutes: entry.endTimeMinutes,
            isLab: entry.isLab,
            sourceType: 'regular',
            timetableEntryId: entry.id,
          ),
        );
        continue;
      }

      if (ex.exceptionType == TimetableExceptionType.cancelled) {
        // Cancelled periods are excluded from the effective schedule.
        continue;
      }

      if (ex.exceptionType == TimetableExceptionType.substitute) {
        // Replaces the original subject while keeping one session.
        sessions.add(
          EffectiveClassSession(
            subjectId: ex.subjectId ?? entry.subjectId,
            startTimeMinutes: ex.startTimeMinutes ?? entry.startTimeMinutes,
            endTimeMinutes: ex.endTimeMinutes ?? entry.endTimeMinutes,
            isLab: ex.isLab,
            sourceType: TimetableExceptionType.substitute,
            timetableEntryId: entry.id,
            exceptionId: ex.id,
            reason: ex.reason,
          ),
        );
        continue;
      }

      if (ex.exceptionType == TimetableExceptionType.rescheduled) {
        // Moves the original session to its new time without duplicating it.
        sessions.add(
          EffectiveClassSession(
            subjectId: ex.subjectId ?? entry.subjectId,
            startTimeMinutes: ex.startTimeMinutes ?? entry.startTimeMinutes,
            endTimeMinutes: ex.endTimeMinutes ?? entry.endTimeMinutes,
            isLab: ex.isLab,
            sourceType: TimetableExceptionType.rescheduled,
            timetableEntryId: entry.id,
            exceptionId: ex.id,
            reason: ex.reason,
          ),
        );
      }
    }

    for (final extra in extras) {
      if (extra.subjectId == null ||
          extra.startTimeMinutes == null ||
          extra.endTimeMinutes == null) {
        continue;
      }
      sessions.add(
        EffectiveClassSession(
          subjectId: extra.subjectId!,
          startTimeMinutes: extra.startTimeMinutes!,
          endTimeMinutes: extra.endTimeMinutes!,
          isLab: extra.isLab,
          sourceType: TimetableExceptionType.extra,
          exceptionId: extra.id,
          reason: extra.reason,
        ),
      );
    }

    sessions.sort((a, b) => a.startTimeMinutes.compareTo(b.startTimeMinutes));
    return sessions;
  }

  Future<void> _ensureNoEffectiveOverlap({
    required DateTime date,
    required int startTimeMinutes,
    required int endTimeMinutes,
    int? excludingExceptionId,
    int? excludingEntryId,
  }) async {
    final isoDate = toIsoDate(date);
    final recurring = await _recurringOn(date);
    final exceptions = await _db.timetableDao.getExceptionsForDate(isoDate);
    final effective = buildEffectiveSchedule(
      recurring: recurring,
      exceptions: exceptions,
      excludingExceptionId: excludingExceptionId,
      excludingEntryId: excludingEntryId,
    );
    final subjects = await _db.subjectsDao.getAllSubjects(
      includeArchived: true,
    );
    final subjectNames = {for (final s in subjects) s.id: s.name};

    for (final session in effective) {
      final overlaps =
          startTimeMinutes < session.endTimeMinutes &&
          session.startTimeMinutes < endTimeMinutes;
      if (overlaps) {
        final name = subjectNames[session.subjectId] ?? 'another class';
        throw ScheduleValidationException(
          'Conflicts with $name (${formatMinutes(session.startTimeMinutes)} '
          '– ${formatMinutes(session.endTimeMinutes)}) on $isoDate.',
        );
      }
    }
  }

  Future<void> _validateException({
    required DateTime date,
    required String exceptionType,
    int? timetableEntryId,
    int? subjectId,
    int? startTimeMinutes,
    int? endTimeMinutes,
    int? excludingExceptionId,
  }) async {
    if (!TimetableExceptionType.all.contains(exceptionType)) {
      throw const ScheduleValidationException('Invalid exception type.');
    }

    final isoDate = toIsoDate(date);

    // Prevent two conflicting exceptions from targeting the same recurring slot.
    if (exceptionType != TimetableExceptionType.extra &&
        timetableEntryId != null) {
      final existing = await _db.timetableDao.getExceptionsForDate(isoDate);
      final duplicate = existing.any(
        (ex) =>
            ex.id != excludingExceptionId &&
            ex.timetableEntryId == timetableEntryId,
      );
      if (duplicate) {
        throw const ScheduleValidationException(
          'This scheduled period already has an exception on this date. '
          'Edit or remove it first.',
        );
      }
    }

    switch (exceptionType) {
      case TimetableExceptionType.cancelled:
        if (timetableEntryId == null) {
          throw const ScheduleValidationException(
            'Select a scheduled period to cancel.',
          );
        }
      case TimetableExceptionType.substitute:
        if (timetableEntryId == null || subjectId == null) {
          throw const ScheduleValidationException(
            'Select both the scheduled period and the substitute subject.',
          );
        }
        await _ensureActiveSubject(subjectId);
      case TimetableExceptionType.rescheduled:
        if (timetableEntryId == null ||
            startTimeMinutes == null ||
            endTimeMinutes == null) {
          throw const ScheduleValidationException(
            'Rescheduled periods require a scheduled period and new times.',
          );
        }
        _validatePeriod(
          dayOfWeek: date.weekday,
          startTimeMinutes: startTimeMinutes,
          endTimeMinutes: endTimeMinutes,
        );
        await _ensureNoEffectiveOverlap(
          date: date,
          startTimeMinutes: startTimeMinutes,
          endTimeMinutes: endTimeMinutes,
          excludingExceptionId: excludingExceptionId,
          excludingEntryId: timetableEntryId,
        );
      case TimetableExceptionType.extra:
        if (subjectId == null ||
            startTimeMinutes == null ||
            endTimeMinutes == null) {
          throw const ScheduleValidationException(
            'Extra classes require a subject, start time, and end time.',
          );
        }
        await _ensureActiveSubject(subjectId);
        _validatePeriod(
          dayOfWeek: date.weekday,
          startTimeMinutes: startTimeMinutes,
          endTimeMinutes: endTimeMinutes,
        );
        await _ensureNoEffectiveOverlap(
          date: date,
          startTimeMinutes: startTimeMinutes,
          endTimeMinutes: endTimeMinutes,
          excludingExceptionId: excludingExceptionId,
        );
    }
  }

  // --- One-off Timetable Exceptions ---

  Stream<List<TimetableException>> watchExceptionsForDate(String isoDate) {
    return _db.timetableDao.watchExceptionsForDate(isoDate);
  }

  Stream<List<TimetableException>> watchExceptionsFrom(String isoDate) {
    return _db.timetableDao.watchExceptionsFrom(isoDate);
  }

  Future<List<TimetableException>> getExceptionsForDate(String isoDate) {
    return _db.timetableDao.getExceptionsForDate(isoDate);
  }

  Future<int> createException({
    required DateTime date,
    required String exceptionType,
    int? timetableEntryId,
    int? subjectId,
    int? startTimeMinutes,
    int? endTimeMinutes,
    bool isLab = false,
    String? reason,
  }) async {
    await _validateException(
      date: date,
      exceptionType: exceptionType,
      timetableEntryId: timetableEntryId,
      subjectId: subjectId,
      startTimeMinutes: startTimeMinutes,
      endTimeMinutes: endTimeMinutes,
    );

    final isoDate = toIsoDate(date);
    final cleanReason = reason?.trim();

    return _db.timetableDao.insertException(
      TimetableExceptionsCompanion.insert(
        date: isoDate,
        exceptionType: exceptionType,
        timetableEntryId: timetableEntryId == null
            ? const Value.absent()
            : Value(timetableEntryId),
        subjectId: subjectId == null ? const Value.absent() : Value(subjectId),
        startTimeMinutes: startTimeMinutes == null
            ? const Value.absent()
            : Value(startTimeMinutes),
        endTimeMinutes: endTimeMinutes == null
            ? const Value.absent()
            : Value(endTimeMinutes),
        isLab: Value(isLab),
        reason: (cleanReason == null || cleanReason.isEmpty)
            ? const Value.absent()
            : Value(cleanReason),
      ),
    );
  }

  Future<void> updateException({
    required TimetableException existing,
    required DateTime date,
    required String exceptionType,
    int? timetableEntryId,
    int? subjectId,
    int? startTimeMinutes,
    int? endTimeMinutes,
    bool isLab = false,
    String? reason,
  }) async {
    await _validateException(
      date: date,
      exceptionType: exceptionType,
      timetableEntryId: timetableEntryId,
      subjectId: subjectId,
      startTimeMinutes: startTimeMinutes,
      endTimeMinutes: endTimeMinutes,
      excludingExceptionId: existing.id,
    );

    final isoDate = toIsoDate(date);
    final cleanReason = reason?.trim();

    await _db.timetableDao.updateException(
      existing.copyWith(
        date: isoDate,
        exceptionType: exceptionType,
        timetableEntryId: Value(timetableEntryId),
        subjectId: Value(subjectId),
        startTimeMinutes: Value(startTimeMinutes),
        endTimeMinutes: Value(endTimeMinutes),
        isLab: isLab,
        reason: Value(
          (cleanReason == null || cleanReason.isEmpty) ? null : cleanReason,
        ),
      ),
    );
  }

  Future<bool> deleteException(int id) async {
    try {
      await _db.timetableDao.deleteExceptionById(id);
      return true;
    } on Exception catch (error) {
      if (!_isConstraintError(error)) rethrow;
      return false;
    }
  }
}
