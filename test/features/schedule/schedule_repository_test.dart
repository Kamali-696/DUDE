import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_constants.dart';
import 'package:dude/features/schedule/data/schedule_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ScheduleRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = ScheduleRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('Subjects', () {
    test('creates, validates, edits, and archives subjects', () async {
      final id = await repo.createSubject(
        name: '  Data Structures  ',
        code: ' CS201 ',
      );

      final created = (await repo.getSubjects()).single;
      expect(created.id, id);
      expect(created.name, 'Data Structures');
      expect(created.code, 'CS201');
      expect(created.attendanceThreshold, isNull);

      await repo.updateSubject(
        existing: created,
        name: 'Algorithms',
        code: 'CS301',
        attendanceThreshold: 80.0,
      );
      final updated = (await repo.getSubjects()).single;
      expect(updated.name, 'Algorithms');
      expect(updated.attendanceThreshold, 80.0);

      await repo.setSubjectArchived(id, archived: true);
      expect(await repo.getSubjects(), isEmpty);
      expect(await repo.getSubjects(includeArchived: true), hasLength(1));

      await repo.setSubjectArchived(id, archived: false);
      expect(await repo.getSubjects(), hasLength(1));
    });

    test('rejects blank names and out-of-range thresholds', () async {
      await expectLater(
        () => repo.createSubject(name: '   '),
        throwsA(isA<ScheduleValidationException>()),
      );
      await expectLater(
        () => repo.createSubject(name: 'Math', attendanceThreshold: -5),
        throwsA(isA<ScheduleValidationException>()),
      );
      await expectLater(
        () => repo.createSubject(name: 'Math', attendanceThreshold: 105),
        throwsA(isA<ScheduleValidationException>()),
      );
    });
  });

  group('Weekly timetable & overlap prevention', () {
    test('orders periods by start time and supports editing', () async {
      final mathId = await repo.createSubject(name: 'Math');
      final labId = await repo.createSubject(name: 'Physics Lab');

      // Insert afternoon slot before morning slot to verify start-time order.
      final afternoonId = await repo.createTimetableEntry(
        dayOfWeek: 1,
        subjectId: labId,
        startTimeMinutes: 14 * 60,
        endTimeMinutes: 16 * 60,
        isLab: true,
      );
      await repo.createTimetableEntry(
        dayOfWeek: 1,
        subjectId: mathId,
        startTimeMinutes: 9 * 60,
        endTimeMinutes: 10 * 60,
      );

      final monday = await repo.watchEntriesForDay(1).first;
      expect(monday.map((e) => e.startTimeMinutes), [540, 840]);
      expect(monday.last.isLab, isTrue);

      // Edit afternoon slot without false self-overlap.
      final afternoonEntry = monday.firstWhere((e) => e.id == afternoonId);
      await repo.updateTimetableEntry(
        existing: afternoonEntry,
        dayOfWeek: 1,
        subjectId: labId,
        startTimeMinutes: 13 * 60,
        endTimeMinutes: 15 * 60,
        isLab: true,
      );

      final updatedMonday = await repo.watchEntriesForDay(1).first;
      expect(updatedMonday.last.startTimeMinutes, 780);
    });

    test(
      'prevents overlapping active periods but allows back-to-back',
      () async {
        final subjectId = await repo.createSubject(name: 'OS');

        await repo.createTimetableEntry(
          dayOfWeek: 2,
          subjectId: subjectId,
          startTimeMinutes: 9 * 60,
          endTimeMinutes: 10 * 60,
        );

        // Back-to-back at 10:00 – 11:00 must succeed.
        await repo.createTimetableEntry(
          dayOfWeek: 2,
          subjectId: subjectId,
          startTimeMinutes: 10 * 60,
          endTimeMinutes: 11 * 60,
        );

        // Overlapping 09:30 – 10:30 must fail.
        await expectLater(
          () => repo.createTimetableEntry(
            dayOfWeek: 2,
            subjectId: subjectId,
            startTimeMinutes: 9 * 60 + 30,
            endTimeMinutes: 10 * 60 + 30,
          ),
          throwsA(isA<ScheduleValidationException>()),
        );
      },
    );

    test(
      'deactivates instead of deleting when attendance history exists',
      () async {
        final subjectId = await repo.createSubject(name: 'DBMS');
        final entryId = await repo.createTimetableEntry(
          dayOfWeek: 3,
          subjectId: subjectId,
          startTimeMinutes: 9 * 60,
          endTimeMinutes: 10 * 60,
        );

        await db.attendanceDao.insertRecord(
          AttendanceRecordsCompanion.insert(
            subjectId: subjectId,
            date: '2026-12-23',
            timetableEntryId: Value(entryId),
            status: const Value(AttendanceStatus.present),
          ),
        );

        final outcome = await repo.deleteTimetableEntry(entryId);
        expect(outcome, DeletePeriodOutcome.deactivated);

        // Hidden from active timetable, but attendance history remains intact.
        expect(await repo.watchEntriesForDay(3).first, isEmpty);
        expect(
          await db.attendanceDao.getRecordsForSubject(subjectId),
          hasLength(1),
        );
      },
    );
  });

  group('One-off timetable exceptions', () {
    test('records extra, substitute, rescheduled, and cancelled overrides '
        'without mutating the recurring timetable', () async {
      final s1 = await repo.createSubject(name: 'Networks');
      final s2 = await repo.createSubject(name: 'AI');

      final slotId = await repo.createTimetableEntry(
        dayOfWeek: 4,
        subjectId: s1,
        startTimeMinutes: 10 * 60,
        endTimeMinutes: 11 * 60,
      );

      final date = DateTime(2026, 12, 31);
      await repo.createException(
        date: date,
        exceptionType: TimetableExceptionType.substitute,
        timetableEntryId: slotId,
        subjectId: s2,
        reason: 'Guest lecture',
      );
      await repo.createException(
        date: date,
        exceptionType: TimetableExceptionType.extra,
        subjectId: s2,
        startTimeMinutes: 15 * 60,
        endTimeMinutes: 16 * 60,
        isLab: true,
      );

      final exceptions = await repo.getExceptionsForDate('2026-12-31');
      expect(exceptions, hasLength(2));

      // Recurring Thursday slot still points to Networks at 10:00.
      final weekly = await repo.watchEntriesForDay(4).first;
      expect(weekly.single.subjectId, s1);
      expect(weekly.single.startTimeMinutes, 600);
    });

    test(
      'prevents overlapping extra classes against effective schedule',
      () async {
        final mathId = await repo.createSubject(name: 'Math');
        final extraId = await repo.createSubject(name: 'Seminar');
        // Thursday, Dec 31, 2026 (weekday = 4)
        final date = DateTime(2026, 12, 31);

        final slotId = await repo.createTimetableEntry(
          dayOfWeek: 4,
          subjectId: mathId,
          startTimeMinutes: 9 * 60,
          endTimeMinutes: 10 * 60,
        );

        // Overlaps recurring Math (09:00 – 10:00).
        await expectLater(
          () => repo.createException(
            date: date,
            exceptionType: TimetableExceptionType.extra,
            subjectId: extraId,
            startTimeMinutes: 9 * 60 + 30,
            endTimeMinutes: 10 * 60 + 30,
          ),
          throwsA(isA<ScheduleValidationException>()),
        );

        // Back-to-back extra (10:00 – 11:00) is allowed.
        await repo.createException(
          date: date,
          exceptionType: TimetableExceptionType.extra,
          subjectId: extraId,
          startTimeMinutes: 10 * 60,
          endTimeMinutes: 11 * 60,
        );

        // Overlapping the first extra class (10:30 – 11:30) must fail.
        await expectLater(
          () => repo.createException(
            date: date,
            exceptionType: TimetableExceptionType.extra,
            subjectId: extraId,
            startTimeMinutes: 10 * 60 + 30,
            endTimeMinutes: 11 * 60 + 30,
          ),
          throwsA(isA<ScheduleValidationException>()),
        );

        // Cancel Math, then an extra class in 09:00 – 10:00 is allowed!
        await repo.createException(
          date: date,
          exceptionType: TimetableExceptionType.cancelled,
          timetableEntryId: slotId,
        );
        await repo.createException(
          date: date,
          exceptionType: TimetableExceptionType.extra,
          subjectId: extraId,
          startTimeMinutes: 9 * 60,
          endTimeMinutes: 10 * 60,
        );

        final effective = await repo.getEffectiveScheduleForDate(date);
        expect(effective, hasLength(2));
        expect(effective.every((s) => s.subjectId == extraId), isTrue);
      },
    );

    test(
      'substitute replaces original period with single effective session',
      () async {
        final originalId = await repo.createSubject(name: 'Math');
        final subId = await repo.createSubject(name: 'Physics');
        final date = DateTime(2026, 12, 31); // Thursday (4)

        final slotId = await repo.createTimetableEntry(
          dayOfWeek: 4,
          subjectId: originalId,
          startTimeMinutes: 9 * 60,
          endTimeMinutes: 10 * 60,
        );

        await repo.createException(
          date: date,
          exceptionType: TimetableExceptionType.substitute,
          timetableEntryId: slotId,
          subjectId: subId,
        );

        final effective = await repo.getEffectiveScheduleForDate(date);
        expect(effective, hasLength(1));
        expect(effective.single.subjectId, subId);
        expect(effective.single.sourceType, TimetableExceptionType.substitute);

        // Second exception targeting the same slot & date is rejected.
        await expectLater(
          () => repo.createException(
            date: date,
            exceptionType: TimetableExceptionType.cancelled,
            timetableEntryId: slotId,
          ),
          throwsA(isA<ScheduleValidationException>()),
        );
      },
    );

    test('cancelled period is excluded from effective schedule', () async {
      final s1 = await repo.createSubject(name: 'OS');
      final date = DateTime(2026, 12, 31);

      final slotId = await repo.createTimetableEntry(
        dayOfWeek: 4,
        subjectId: s1,
        startTimeMinutes: 11 * 60,
        endTimeMinutes: 12 * 60,
      );

      await repo.createException(
        date: date,
        exceptionType: TimetableExceptionType.cancelled,
        timetableEntryId: slotId,
      );

      expect(await repo.getEffectiveScheduleForDate(date), isEmpty);
      // Recurring timetable remains intact.
      expect(await repo.watchEntriesForDay(4).first, hasLength(1));
    });

    test(
      'rescheduled class moves without duplicating effective sessions',
      () async {
        final s1 = await repo.createSubject(name: 'Algorithms');
        final s2 = await repo.createSubject(name: 'DBMS');
        final date = DateTime(2026, 12, 31);

        final slot1 = await repo.createTimetableEntry(
          dayOfWeek: 4,
          subjectId: s1,
          startTimeMinutes: 9 * 60,
          endTimeMinutes: 10 * 60,
        );
        await repo.createTimetableEntry(
          dayOfWeek: 4,
          subjectId: s2,
          startTimeMinutes: 11 * 60,
          endTimeMinutes: 12 * 60,
        );

        // Moving slot1 into DBMS (11:00 – 12:00) must fail.
        await expectLater(
          () => repo.createException(
            date: date,
            exceptionType: TimetableExceptionType.rescheduled,
            timetableEntryId: slot1,
            startTimeMinutes: 11 * 60,
            endTimeMinutes: 12 * 60,
          ),
          throwsA(isA<ScheduleValidationException>()),
        );

        // Moving slot1 to 09:30 – 10:30 (overlapping only its own old slot) works.
        await repo.createException(
          date: date,
          exceptionType: TimetableExceptionType.rescheduled,
          timetableEntryId: slot1,
          startTimeMinutes: 9 * 60 + 30,
          endTimeMinutes: 10 * 60 + 30,
        );

        final effective = await repo.getEffectiveScheduleForDate(date);
        expect(effective, hasLength(2));
        expect(effective.first.startTimeMinutes, 9 * 60 + 30);
        expect(effective.first.sourceType, TimetableExceptionType.rescheduled);
        expect(effective.last.subjectId, s2);
      },
    );

    test('edits and deletes exceptions cleanly', () async {
      final s1 = await repo.createSubject(name: 'English');
      final date = DateTime(2026, 12, 31);

      final exId = await repo.createException(
        date: date,
        exceptionType: TimetableExceptionType.extra,
        subjectId: s1,
        startTimeMinutes: 15 * 60,
        endTimeMinutes: 16 * 60,
        reason: 'Initial',
      );

      final existing = (await repo.getExceptionsForDate('2026-12-31')).single;
      await repo.updateException(
        existing: existing,
        date: date,
        exceptionType: TimetableExceptionType.extra,
        subjectId: s1,
        startTimeMinutes: 15 * 60 + 30,
        endTimeMinutes: 16 * 60 + 30,
        reason: 'Moved 30m later',
      );

      final updated = (await repo.getExceptionsForDate('2026-12-31')).single;
      expect(updated.startTimeMinutes, 15 * 60 + 30);
      expect(updated.reason, 'Moved 30m later');

      expect(await repo.deleteException(exId), isTrue);
      expect(await repo.getExceptionsForDate('2026-12-31'), isEmpty);
    });

    test('prevents overlapping extra classes against effective schedule', () async {
      final mathId = await repo.createSubject(name: 'Math');
      final extraId = await repo.createSubject(name: 'Seminar');
      // Thursday, Dec 31, 2026 (weekday = 4)
      final date = DateTime(2026, 12, 31);

      final slotId = await repo.createTimetableEntry(
        dayOfWeek: 4,
        subjectId: mathId,
        startTimeMinutes: 9 * 60,
        endTimeMinutes: 10 * 60,
      );

      // Overlaps recurring Math (09:00 – 10:00).
      await expectLater(
        () => repo.createException(
          date: date,
          exceptionType: TimetableExceptionType.extra,
          subjectId: extraId,
          startTimeMinutes: 9 * 60 + 30,
          endTimeMinutes: 10 * 60 + 30,
        ),
        throwsA(isA<ScheduleValidationException>()),
      );

      // Back-to-back extra (10:00 – 11:00) is allowed.
      await repo.createException(
        date: date,
        exceptionType: TimetableExceptionType.extra,
        subjectId: extraId,
        startTimeMinutes: 10 * 60,
        endTimeMinutes: 11 * 60,
      );

      // Overlapping the first extra class (10:30 – 11:30) must fail.
      await expectLater(
        () => repo.createException(
          date: date,
          exceptionType: TimetableExceptionType.extra,
          subjectId: extraId,
          startTimeMinutes: 10 * 60 + 30,
          endTimeMinutes: 11 * 60 + 30,
        ),
        throwsA(isA<ScheduleValidationException>()),
      );

      // Cancel Math, then an extra class in 09:00 – 10:00 is allowed!
      await repo.createException(
        date: date,
        exceptionType: TimetableExceptionType.cancelled,
        timetableEntryId: slotId,
      );
      await repo.createException(
        date: date,
        exceptionType: TimetableExceptionType.extra,
        subjectId: extraId,
        startTimeMinutes: 9 * 60,
        endTimeMinutes: 10 * 60,
      );

      final effective = await repo.getEffectiveScheduleForDate(date);
      expect(effective, hasLength(2));
      expect(effective.every((s) => s.subjectId == extraId), isTrue);
    });

    test('substitute replaces original period with single effective session', () async {
      final originalId = await repo.createSubject(name: 'Math');
      final subId = await repo.createSubject(name: 'Physics');
      final date = DateTime(2026, 12, 31); // Thursday (4)

      final slotId = await repo.createTimetableEntry(
        dayOfWeek: 4,
        subjectId: originalId,
        startTimeMinutes: 9 * 60,
        endTimeMinutes: 10 * 60,
      );

      await repo.createException(
        date: date,
        exceptionType: TimetableExceptionType.substitute,
        timetableEntryId: slotId,
        subjectId: subId,
      );

      final effective = await repo.getEffectiveScheduleForDate(date);
      expect(effective, hasLength(1));
      expect(effective.single.subjectId, subId);
      expect(effective.single.sourceType, TimetableExceptionType.substitute);

      // Second exception targeting the same slot & date is rejected.
      await expectLater(
        () => repo.createException(
          date: date,
          exceptionType: TimetableExceptionType.cancelled,
          timetableEntryId: slotId,
        ),
        throwsA(isA<ScheduleValidationException>()),
      );
    });

    test('cancelled period is excluded from effective schedule', () async {
      final s1 = await repo.createSubject(name: 'OS');
      final date = DateTime(2026, 12, 31);

      final slotId = await repo.createTimetableEntry(
        dayOfWeek: 4,
        subjectId: s1,
        startTimeMinutes: 11 * 60,
        endTimeMinutes: 12 * 60,
      );

      await repo.createException(
        date: date,
        exceptionType: TimetableExceptionType.cancelled,
        timetableEntryId: slotId,
      );

      expect(await repo.getEffectiveScheduleForDate(date), isEmpty);
      // Recurring timetable remains intact.
      expect(await repo.watchEntriesForDay(4).first, hasLength(1));
    });

    test('rescheduled class moves without duplicating effective sessions', () async {
      final s1 = await repo.createSubject(name: 'Algorithms');
      final s2 = await repo.createSubject(name: 'DBMS');
      final date = DateTime(2026, 12, 31);

      final slot1 = await repo.createTimetableEntry(
        dayOfWeek: 4,
        subjectId: s1,
        startTimeMinutes: 9 * 60,
        endTimeMinutes: 10 * 60,
      );
      await repo.createTimetableEntry(
        dayOfWeek: 4,
        subjectId: s2,
        startTimeMinutes: 11 * 60,
        endTimeMinutes: 12 * 60,
      );

      // Moving slot1 into DBMS (11:00 – 12:00) must fail.
      await expectLater(
        () => repo.createException(
          date: date,
          exceptionType: TimetableExceptionType.rescheduled,
          timetableEntryId: slot1,
          startTimeMinutes: 11 * 60,
          endTimeMinutes: 12 * 60,
        ),
        throwsA(isA<ScheduleValidationException>()),
      );

      // Moving slot1 to 09:30 – 10:30 (overlapping only its own old slot) works.
      await repo.createException(
        date: date,
        exceptionType: TimetableExceptionType.rescheduled,
        timetableEntryId: slot1,
        startTimeMinutes: 9 * 60 + 30,
        endTimeMinutes: 10 * 60 + 30,
      );

      final effective = await repo.getEffectiveScheduleForDate(date);
      expect(effective, hasLength(2));
      expect(effective.first.startTimeMinutes, 9 * 60 + 30);
      expect(effective.first.sourceType, TimetableExceptionType.rescheduled);
      expect(effective.last.subjectId, s2);
    });

    test('edits and deletes exceptions cleanly', () async {
      final s1 = await repo.createSubject(name: 'English');
      final date = DateTime(2026, 12, 31);

      final exId = await repo.createException(
        date: date,
        exceptionType: TimetableExceptionType.extra,
        subjectId: s1,
        startTimeMinutes: 15 * 60,
        endTimeMinutes: 16 * 60,
        reason: 'Initial',
      );

      final existing = (await repo.getExceptionsForDate('2026-12-31')).single;
      await repo.updateException(
        existing: existing,
        date: date,
        exceptionType: TimetableExceptionType.extra,
        subjectId: s1,
        startTimeMinutes: 15 * 60 + 30,
        endTimeMinutes: 16 * 60 + 30,
        reason: 'Moved 30m later',
      );

      final updated = (await repo.getExceptionsForDate('2026-12-31')).single;
      expect(updated.startTimeMinutes, 15 * 60 + 30);
      expect(updated.reason, 'Moved 30m later');

      expect(await repo.deleteException(exId), isTrue);
      expect(await repo.getExceptionsForDate('2026-12-31'), isEmpty);
    });
  });

  group('Archived subject guards & file persistence', () {
    test(
      'rejects archived subjects when creating periods or exceptions',
      () async {
        final archivedId = await repo.createSubject(name: 'Legacy');
        await repo.setSubjectArchived(archivedId, archived: true);

        await expectLater(
          () => repo.createTimetableEntry(
            dayOfWeek: 1,
            subjectId: archivedId,
            startTimeMinutes: 9 * 60,
            endTimeMinutes: 10 * 60,
          ),
          throwsA(isA<ScheduleValidationException>()),
        );

        await expectLater(
          () => repo.createException(
            date: DateTime(2026, 12, 28),
            exceptionType: TimetableExceptionType.extra,
            subjectId: archivedId,
            startTimeMinutes: 15 * 60,
            endTimeMinutes: 16 * 60,
          ),
          throwsA(isA<ScheduleValidationException>()),
        );
      },
    );

    test(
      'persists subjects, periods, and exceptions across DB reopen',
      () async {
        final tempDir = await Directory.systemTemp.createTemp(
          'dude_phase4_db_',
        );
        final dbFile = File('${tempDir.path}/dude_test.sqlite');
        try {
          final db1 = AppDatabase.forTesting(NativeDatabase(dbFile));
          final repo1 = ScheduleRepository(db1);
          final subjectId = await repo1.createSubject(
            name: 'Networks',
            code: 'CS350',
            attendanceThreshold: 80,
          );
          final entryId = await repo1.createTimetableEntry(
            dayOfWeek: 5,
            subjectId: subjectId,
            startTimeMinutes: 10 * 60,
            endTimeMinutes: 11 * 60,
            isLab: true,
          );
          await repo1.createException(
            date: DateTime(2027, 1, 1),
            exceptionType: TimetableExceptionType.cancelled,
            timetableEntryId: entryId,
            reason: 'Holiday',
          );
          await db1.close();

          final db2 = AppDatabase.forTesting(NativeDatabase(dbFile));
          final repo2 = ScheduleRepository(db2);
          final subjects = await repo2.getSubjects();
          final friday = await repo2.watchEntriesForDay(5).first;
          final exceptions = await repo2.getExceptionsForDate('2027-01-01');
          expect(subjects.single.name, 'Networks');
          expect(subjects.single.attendanceThreshold, 80);
          expect(friday.single.isLab, isTrue);
          expect(exceptions.single.reason, 'Holiday');
          await db2.close();
        } finally {
          if (await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        }
      },
    );
  });

  group('Archived subject guards & file persistence', () {
    test('rejects archived subjects when creating periods or exceptions', () async {
      final archivedId = await repo.createSubject(name: 'Legacy');
      await repo.setSubjectArchived(archivedId, archived: true);

      await expectLater(
        () => repo.createTimetableEntry(
          dayOfWeek: 1,
          subjectId: archivedId,
          startTimeMinutes: 9 * 60,
          endTimeMinutes: 10 * 60,
        ),
        throwsA(isA<ScheduleValidationException>()),
      );

      await expectLater(
        () => repo.createException(
          date: DateTime(2026, 12, 28),
          exceptionType: TimetableExceptionType.extra,
          subjectId: archivedId,
          startTimeMinutes: 15 * 60,
          endTimeMinutes: 16 * 60,
        ),
        throwsA(isA<ScheduleValidationException>()),
      );
    });

    test('persists subjects, periods, and exceptions across DB reopen', () async {
      final tempDir = await Directory.systemTemp.createTemp('dude_phase4_db_');
      final dbFile = File('${tempDir.path}/dude_test.sqlite');
      try {
        final db1 = AppDatabase.forTesting(NativeDatabase(dbFile));
        final repo1 = ScheduleRepository(db1);
        final subjectId = await repo1.createSubject(
          name: 'Networks',
          code: 'CS350',
          attendanceThreshold: 80,
        );
        final entryId = await repo1.createTimetableEntry(
          dayOfWeek: 5,
          subjectId: subjectId,
          startTimeMinutes: 10 * 60,
          endTimeMinutes: 11 * 60,
          isLab: true,
        );
        await repo1.createException(
          date: DateTime(2027, 1, 1),
          exceptionType: TimetableExceptionType.cancelled,
          timetableEntryId: entryId,
          reason: 'Holiday',
        );
        await db1.close();

        final db2 = AppDatabase.forTesting(NativeDatabase(dbFile));
        final repo2 = ScheduleRepository(db2);
        final subjects = await repo2.getSubjects();
        final friday = await repo2.watchEntriesForDay(5).first;
        final exceptions = await repo2.getExceptionsForDate('2027-01-01');
        expect(subjects.single.name, 'Networks');
        expect(subjects.single.attendanceThreshold, 80);
        expect(friday.single.isLab, isTrue);
        expect(exceptions.single.reason, 'Holiday');
        await db2.close();
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });
  });
}
