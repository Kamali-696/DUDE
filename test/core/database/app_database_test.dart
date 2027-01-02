import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_constants.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'initializes with schema v4, foreign keys ON, and no fake data',
    () async {
      expect(db.schemaVersion, 4);

      final fkResult = await db.customSelect('PRAGMA foreign_keys').getSingle();
      expect(fkResult.data.values.first, 1);

      expect(
        await db.subjectsDao.getAllSubjects(includeArchived: true),
        isEmpty,
      );
      expect(await db.tasksDao.getAllTasks(includeArchived: true), isEmpty);
      expect(await db.notesDao.getAllNotes(includeArchived: true), isEmpty);
      expect(await db.ideasDao.getAllIdeas(), isEmpty);
      expect(await db.moodDao.getAllMoodEntries(), isEmpty);
      expect(await db.settingsDao.getAllSettings(), isEmpty);
    },
  );

  group('Subjects & validation', () {
    test('inserts, retrieves, updates, and archives subjects', () async {
      final id = await db.subjectsDao.insertSubject(
        SubjectsCompanion.insert(
          name: 'Algorithms',
          code: const Value('CS301'),
        ),
      );

      final subject = await db.subjectsDao.getSubjectById(id);
      expect(subject, isNotNull);
      expect(subject!.name, 'Algorithms');
      expect(subject.code, 'CS301');
      expect(subject.attendanceThreshold, isNull);
      expect(subject.isArchived, isFalse);

      await db.subjectsDao.updateSubject(
        subject.copyWith(attendanceThreshold: const Value(80.0)),
      );
      expect(
        (await db.subjectsDao.getSubjectById(id))!.attendanceThreshold,
        80.0,
      );

      await db.subjectsDao.setArchived(id, archived: true);
      expect(await db.subjectsDao.getAllSubjects(), isEmpty);
      expect(
        await db.subjectsDao.getAllSubjects(includeArchived: true),
        hasLength(1),
      );
    });

    test('rejects invalid attendance thresholds and blank names', () async {
      await expectLater(
        () => db.subjectsDao.insertSubject(
          SubjectsCompanion.insert(
            name: 'Too Low',
            attendanceThreshold: const Value(-1),
          ),
        ),
        throwsA(isA<SqliteException>()),
      );

      await expectLater(
        () => db.subjectsDao.insertSubject(
          SubjectsCompanion.insert(
            name: 'Too High',
            attendanceThreshold: const Value(100.1),
          ),
        ),
        throwsA(isA<SqliteException>()),
      );

      await expectLater(
        () =>
            db.subjectsDao.insertSubject(SubjectsCompanion.insert(name: '   ')),
        throwsA(isA<SqliteException>()),
      );
    });
  });

  group('Timetable & exceptions', () {
    test(
      'links timetable entries to subjects and validates times/days',
      () async {
        final subjectId = await db.subjectsDao.insertSubject(
          SubjectsCompanion.insert(name: 'Operating Systems'),
        );

        final entryId = await db.timetableDao.insertEntry(
          TimetableEntriesCompanion.insert(
            dayOfWeek: 1,
            subjectId: subjectId,
            startTimeMinutes: 9 * 60,
            endTimeMinutes: 10 * 60,
            isLab: const Value(true),
          ),
        );

        final mondayEntries = await db.timetableDao.getEntriesForDay(1);
        expect(mondayEntries, hasLength(1));
        expect(mondayEntries.first.id, entryId);
        expect(mondayEntries.first.isLab, isTrue);

        // Invalid day of week
        await expectLater(
          () => db.timetableDao.insertEntry(
            TimetableEntriesCompanion.insert(
              dayOfWeek: 8,
              subjectId: subjectId,
              startTimeMinutes: 540,
              endTimeMinutes: 600,
            ),
          ),
          throwsA(isA<SqliteException>()),
        );

        // End time before or equal to start time
        await expectLater(
          () => db.timetableDao.insertEntry(
            TimetableEntriesCompanion.insert(
              dayOfWeek: 2,
              subjectId: subjectId,
              startTimeMinutes: 600,
              endTimeMinutes: 600,
            ),
          ),
          throwsA(isA<SqliteException>()),
        );
      },
    );

    test(
      'records substitute/extra exceptions without altering weekly slot',
      () async {
        final originalSubject = await db.subjectsDao.insertSubject(
          SubjectsCompanion.insert(name: 'Math'),
        );
        final substituteSubject = await db.subjectsDao.insertSubject(
          SubjectsCompanion.insert(name: 'Physics'),
        );

        final slotId = await db.timetableDao.insertEntry(
          TimetableEntriesCompanion.insert(
            dayOfWeek: 2,
            subjectId: originalSubject,
            startTimeMinutes: 600,
            endTimeMinutes: 660,
          ),
        );

        await db.timetableDao.insertException(
          TimetableExceptionsCompanion.insert(
            date: '2026-12-29',
            exceptionType: TimetableExceptionType.substitute,
            timetableEntryId: Value(slotId),
            subjectId: Value(substituteSubject),
            reason: const Value('Faculty swap'),
          ),
        );

        // Original recurring timetable slot must still point to Math.
        final slot = await db.timetableDao.getEntryById(slotId);
        expect(slot!.subjectId, originalSubject);

        final exceptions = await db.timetableDao.getExceptionsForDate(
          '2026-12-29',
        );
        expect(exceptions, hasLength(1));
        expect(exceptions.first.subjectId, substituteSubject);
      },
    );
  });

  group('Attendance', () {
    test(
      'excludes pending and cancelled classes from percentage math',
      () async {
        final subjectId = await db.subjectsDao.insertSubject(
          SubjectsCompanion.insert(name: 'DBMS Lab'),
        );

        // Initially zero conducted classes -> percentage is null.
        final emptySummary = await db.attendanceDao.getSummaryForSubject(
          subjectId,
        );
        expect(emptySummary.conducted, 0);
        expect(emptySummary.percentage, isNull);

        // 1 lab present, 1 absent, 1 cancelled, 1 unmarked/pending
        await db.attendanceDao.insertRecord(
          AttendanceRecordsCompanion.insert(
            subjectId: subjectId,
            date: '2026-12-01',
            status: const Value(AttendanceStatus.present),
          ),
        );
        await db.attendanceDao.insertRecord(
          AttendanceRecordsCompanion.insert(
            subjectId: subjectId,
            date: '2026-12-02',
            status: const Value(AttendanceStatus.absent),
          ),
        );
        await db.attendanceDao.insertRecord(
          AttendanceRecordsCompanion.insert(
            subjectId: subjectId,
            date: '2026-12-03',
            status: const Value(AttendanceStatus.cancelled),
          ),
        );
        // Default status when omitted must stay `pending`.
        final pendingId = await db.attendanceDao.insertRecord(
          AttendanceRecordsCompanion.insert(
            subjectId: subjectId,
            date: '2026-12-04',
          ),
        );
        expect(
          (await db.attendanceDao.getRecordById(pendingId))!.status,
          AttendanceStatus.pending,
        );

        final summary = await db.attendanceDao.getSummaryForSubject(subjectId);
        expect(summary.present, 1);
        expect(summary.absent, 1);
        expect(summary.cancelled, 1);
        expect(summary.pending, 1);
        expect(summary.conducted, 2);
        expect(summary.percentage, 50.0);
      },
    );

    test(
      'validates status and prevents duplicate weekly slot attendance',
      () async {
        final subjectId = await db.subjectsDao.insertSubject(
          SubjectsCompanion.insert(name: 'Networks'),
        );
        final slotId = await db.timetableDao.insertEntry(
          TimetableEntriesCompanion.insert(
            dayOfWeek: 3,
            subjectId: subjectId,
            startTimeMinutes: 540,
            endTimeMinutes: 600,
          ),
        );

        await expectLater(
          () => db.attendanceDao.insertRecord(
            AttendanceRecordsCompanion.insert(
              subjectId: subjectId,
              date: '2026-12-09',
              status: const Value('excused'),
            ),
          ),
          throwsA(isA<SqliteException>()),
        );

        await db.attendanceDao.insertRecord(
          AttendanceRecordsCompanion.insert(
            subjectId: subjectId,
            date: '2026-12-09',
            timetableEntryId: Value(slotId),
            status: const Value(AttendanceStatus.present),
          ),
        );

        // Duplicate entry for exact same slot and date must fail.
        await expectLater(
          () => db.attendanceDao.insertRecord(
            AttendanceRecordsCompanion.insert(
              subjectId: subjectId,
              date: '2026-12-09',
              timetableEntryId: Value(slotId),
              status: const Value(AttendanceStatus.absent),
            ),
          ),
          throwsA(isA<SqliteException>()),
        );
      },
    );

    test('archiving a subject preserves all attendance history', () async {
      final subjectId = await db.subjectsDao.insertSubject(
        SubjectsCompanion.insert(name: 'Compiler Design'),
      );
      await db.attendanceDao.insertRecord(
        AttendanceRecordsCompanion.insert(
          subjectId: subjectId,
          date: '2026-12-10',
          status: const Value(AttendanceStatus.present),
        ),
      );

      await db.subjectsDao.setArchived(subjectId, archived: true);

      final records = await db.attendanceDao.getRecordsForSubject(subjectId);
      expect(records, hasLength(1));
      expect(records.first.status, AttendanceStatus.present);
    });
  });

  group('Foreign-key enforcement & transactions', () {
    test(
      'blocks deleting a subject referenced by attendance or timetable',
      () async {
        final subjectId = await db.subjectsDao.insertSubject(
          SubjectsCompanion.insert(name: 'AI'),
        );
        await db.attendanceDao.insertRecord(
          AttendanceRecordsCompanion.insert(
            subjectId: subjectId,
            date: '2026-12-11',
            status: const Value(AttendanceStatus.present),
          ),
        );

        await expectLater(
          () => db.subjectsDao.deleteSubjectById(subjectId),
          throwsA(isA<SqliteException>()),
        );
      },
    );

    test(
      'rolls back timetable exception when attendance insert fails',
      () async {
        final subjectId = await db.subjectsDao.insertSubject(
          SubjectsCompanion.insert(name: 'Cloud'),
        );

        await expectLater(
          () => db.attendanceDao.recordWithException(
            exception: TimetableExceptionsCompanion.insert(
              date: '2026-12-15',
              exceptionType: TimetableExceptionType.extra,
              subjectId: Value(subjectId),
            ),
            attendance: AttendanceRecordsCompanion.insert(
              subjectId: subjectId,
              date: '2026-12-15',
              // Invalid status triggers CHECK failure and rollback.
              status: const Value('invalid_status'),
            ),
          ),
          throwsA(isA<SqliteException>()),
        );

        expect(
          await db.timetableDao.getExceptionsForDate('2026-12-15'),
          isEmpty,
        );
      },
    );

    test(
      'rolls back note insert when an attached image path is blank',
      () async {
        await expectLater(
          () => db.notesDao.insertNoteWithImages(
            note: NotesCompanion.insert(
              title: const Value('Lecture 1'),
              content: const Value('Rollback test'),
            ),
            imagePaths: const ['/valid/path.png', '   '],
          ),
          throwsA(isA<SqliteException>()),
        );

        expect(await db.notesDao.getAllNotes(includeArchived: true), isEmpty);
      },
    );
  });

  group('Notes & note images', () {
    test('stores ordered image paths and cascades delete with note', () async {
      final subjectId = await db.subjectsDao.insertSubject(
        SubjectsCompanion.insert(name: 'UI Engineering'),
      );

      final noteId = await db.notesDao.insertNoteWithImages(
        note: NotesCompanion.insert(
          title: const Value('Design notes'),
          content: const Value('Use 8dp spacing'),
          subjectId: Value(subjectId),
        ),
        imagePaths: const ['/storage/img1.jpg', '/storage/img2.jpg'],
      );

      final images = await db.notesDao.getImagesForNote(noteId);
      expect(images.map((i) => i.filePath), [
        '/storage/img1.jpg',
        '/storage/img2.jpg',
      ]);
      expect(images.map((i) => i.displayOrder), [0, 1]);

      await db.notesDao.deleteNoteById(noteId);
      expect(await db.notesDao.getImagesForNote(noteId), isEmpty);
    });
  });

  group('Tasks, Ideas, MoodEntries & Settings', () {
    test('inserts, completes, and archives tasks', () async {
      final due = DateTime(2026, 12, 30, 18, 0);
      final id = await db.tasksDao.insertTask(
        TasksCompanion.insert(
          title: 'Finish report',
          description: const Value('Include diagrams'),
          deadline: Value(due),
        ),
      );

      await db.tasksDao.setCompleted(id, isCompleted: true);
      final task = await db.tasksDao.getTaskById(id);
      expect(task!.isCompleted, isTrue);
      expect(task.deadline, due);

      await db.tasksDao.setArchived(id, archived: true);
      expect(await db.tasksDao.getAllTasks(), isEmpty);
      expect(
        await db.tasksDao.getAllTasks(includeArchived: true),
        hasLength(1),
      );
    });

    test('inserts ideas, updates status, and rejects invalid status', () async {
      final id = await db.ideasDao.insertIdea(
        IdeasCompanion.insert(
          title: 'Voice quick capture',
          category: const Value('Features'),
          priority: const Value(IdeaPriority.high),
        ),
      );

      await db.ideasDao.updateStatus(id, IdeaStatus.inProgress);
      final idea = await db.ideasDao.getIdeaById(id);
      expect(idea!.status, IdeaStatus.inProgress);

      await expectLater(
        () => db.ideasDao.updateStatus(id, 'archived_invalid'),
        throwsA(isA<SqliteException>()),
      );
    });

    test('inserts and retrieves mood entries', () async {
      final id = await db.moodDao.insertMoodEntry(
        MoodEntriesCompanion.insert(
          moodCategory: 'Calm',
          favouriteMessage: const Value('One steady step at a time.'),
        ),
      );

      final entry = await db.moodDao.getMoodEntryById(id);
      expect(entry!.moodCategory, 'Calm');
      expect(entry.favouriteMessage, 'One steady step at a time.');
    });

    test('reads, upserts, and deletes settings by unique key', () async {
      expect(await db.settingsDao.getValue('theme_mode'), isNull);

      await db.settingsDao.setValue('theme_mode', 'system');
      expect(await db.settingsDao.getValue('theme_mode'), 'system');

      await db.settingsDao.setValue('theme_mode', 'dark');
      expect(await db.settingsDao.getValue('theme_mode'), 'dark');
      expect(await db.settingsDao.getAllSettings(), hasLength(1));

      await db.settingsDao.deleteValue('theme_mode');
      expect(await db.settingsDao.getValue('theme_mode'), isNull);
    });
  });

  test('upgrading from v3 keeps tasks and adds an empty start time', () async {
    final old = AppDatabase.forTesting(
      NativeDatabase.memory(
        setup: (raw) => raw.execute("""
          CREATE TABLE tasks (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            description TEXT NOT NULL DEFAULT '',
            deadline INTEGER NULL,
            priority TEXT NOT NULL DEFAULT 'medium',
            is_completed INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL DEFAULT 0,
            is_archived INTEGER NOT NULL DEFAULT 0
          );
          INSERT INTO tasks (title, deadline, priority)
          VALUES ('Old task', 1800000000, 'high');
          PRAGMA user_version = 3;
        """),
      ),
    );
    addTearDown(old.close);

    final task = (await old.tasksDao.getAllTasks()).single;
    expect(task.title, 'Old task');
    expect(task.priority, 'high');
    expect(
      task.deadline,
      DateTime.fromMillisecondsSinceEpoch(1800000000 * 1000),
    );
    expect(task.startsAt, isNull);

    await old.tasksDao.updateTask(
      task.copyWith(startsAt: Value(DateTime(2027, 1, 5, 11, 30))),
    );
    expect(
      (await old.tasksDao.getTaskById(task.id))!.startsAt,
      DateTime(2027, 1, 5, 11, 30),
    );
  });
}
