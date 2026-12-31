import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/timetable_entries_table.dart';
import '../tables/timetable_exceptions_table.dart';

part 'timetable_dao.g.dart';

/// Data Access Object for recurring [TimetableEntries] and date-specific
/// [TimetableExceptions] (substitutes, extras, reschedules, cancellations).
@DriftAccessor(tables: [TimetableEntries, TimetableExceptions])
class TimetableDao extends DatabaseAccessor<AppDatabase>
    with _$TimetableDaoMixin {
  TimetableDao(super.db);

  // --- Recurring weekly timetable entries ---

  Future<int> insertEntry(TimetableEntriesCompanion entry) {
    return into(timetableEntries).insert(entry);
  }

  Future<TimetableEntry?> getEntryById(int id) {
    return (select(
      timetableEntries,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<TimetableEntry>> getEntriesForDay(
    int dayOfWeek, {
    bool activeOnly = true,
  }) {
    final query = select(timetableEntries)
      ..where((t) => t.dayOfWeek.equals(dayOfWeek))
      ..orderBy([(t) => OrderingTerm.asc(t.startTimeMinutes)]);
    if (activeOnly) {
      query.where((t) => t.isActive.equals(true));
    }
    return query.get();
  }

  Stream<List<TimetableEntry>> watchEntriesForDay(
    int dayOfWeek, {
    bool activeOnly = true,
  }) {
    final query = select(timetableEntries)
      ..where((t) => t.dayOfWeek.equals(dayOfWeek))
      ..orderBy([(t) => OrderingTerm.asc(t.startTimeMinutes)]);
    if (activeOnly) {
      query.where((t) => t.isActive.equals(true));
    }
    return query.watch();
  }

  Future<List<TimetableEntry>> getAllEntries({bool activeOnly = true}) {
    final query = select(timetableEntries)
      ..orderBy([
        (t) => OrderingTerm.asc(t.dayOfWeek),
        (t) => OrderingTerm.asc(t.startTimeMinutes),
      ]);
    if (activeOnly) {
      query.where((t) => t.isActive.equals(true));
    }
    return query.get();
  }

  Stream<List<TimetableEntry>> watchAllEntries({bool activeOnly = true}) {
    final query = select(timetableEntries)
      ..orderBy([
        (t) => OrderingTerm.asc(t.dayOfWeek),
        (t) => OrderingTerm.asc(t.startTimeMinutes),
      ]);
    if (activeOnly) {
      query.where((t) => t.isActive.equals(true));
    }
    return query.watch();
  }

  Future<bool> updateEntry(TimetableEntry entry) {
    return update(timetableEntries).replace(entry);
  }

  Future<int> setEntryActive(int id, {required bool isActive}) {
    return (update(timetableEntries)..where((t) => t.id.equals(id))).write(
      TimetableEntriesCompanion(isActive: Value(isActive)),
    );
  }

  Future<int> deleteEntryById(int id) {
    return (delete(timetableEntries)..where((t) => t.id.equals(id))).go();
  }

  // --- Date-specific timetable exceptions ---

  Future<int> insertException(TimetableExceptionsCompanion exception) {
    return into(timetableExceptions).insert(exception);
  }

  Future<List<TimetableException>> getExceptionsForDate(String isoDate) {
    return (select(timetableExceptions)
          ..where((t) => t.date.equals(isoDate))
          ..orderBy([(t) => OrderingTerm.asc(t.startTimeMinutes)]))
        .get();
  }

  Stream<List<TimetableException>> watchExceptionsForDate(String isoDate) {
    return (select(timetableExceptions)
          ..where((t) => t.date.equals(isoDate))
          ..orderBy([(t) => OrderingTerm.asc(t.startTimeMinutes)]))
        .watch();
  }

  /// Exceptions on or after [isoDate].
  Stream<List<TimetableException>> watchExceptionsFrom(String isoDate) {
    return (select(
      timetableExceptions,
    )..where((t) => t.date.isBiggerOrEqualValue(isoDate))).watch();
  }

  Future<bool> updateException(TimetableException exception) {
    return update(timetableExceptions).replace(exception);
  }

  Future<int> deleteExceptionById(int id) {
    return (delete(timetableExceptions)..where((t) => t.id.equals(id))).go();
  }
}
