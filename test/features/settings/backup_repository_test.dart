import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/migrations/app_migrations.dart';
import 'package:dude/features/settings/data/backup_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase sourceDb;
  late AppDatabase targetDb;

  setUp(() {
    sourceDb = AppDatabase.forTesting(NativeDatabase.memory());
    targetDb = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await sourceDb.close();
    await targetDb.close();
  });

  Future<void> seedAllTables(AppDatabase db) async {
    final subjectDefault = await db
        .into(db.subjects)
        .insert(
          SubjectsCompanion.insert(
            name: 'Algorithms',
            code: const Value('CS301'),
            attendanceThreshold: const Value(null),
          ),
        );
    final subjectExplicit75 = await db
        .into(db.subjects)
        .insert(
          SubjectsCompanion.insert(
            name: 'DBMS',
            attendanceThreshold: const Value(75.0),
          ),
        );
    final entryId = await db
        .into(db.timetableEntries)
        .insert(
          TimetableEntriesCompanion.insert(
            dayOfWeek: 1,
            subjectId: subjectDefault,
            startTimeMinutes: 540,
            endTimeMinutes: 600,
          ),
        );
    final exceptionId = await db
        .into(db.timetableExceptions)
        .insert(
          TimetableExceptionsCompanion.insert(
            date: '2026-12-28',
            exceptionType: 'substitute',
            timetableEntryId: Value(entryId),
            subjectId: Value(subjectExplicit75),
          ),
        );
    await db
        .into(db.attendanceRecords)
        .insert(
          AttendanceRecordsCompanion.insert(
            subjectId: subjectExplicit75,
            date: '2026-12-28',
            status: const Value('present'),
            timetableEntryId: Value(entryId),
            timetableExceptionId: Value(exceptionId),
            remarks: const Value('Covered indexing'),
          ),
        );
    final noteId = await db
        .into(db.notes)
        .insert(
          NotesCompanion.insert(
            title: const Value('Graph Traversal'),
            content: const Value('BFS vs DFS notes'),
            subjectId: Value(subjectDefault),
          ),
        );
    await db
        .into(db.noteImages)
        .insert(
          NoteImagesCompanion.insert(
            noteId: noteId,
            filePath: '/app/note_images/bfs.png',
            displayOrder: const Value(0),
          ),
        );
    await db
        .into(db.tasks)
        .insert(
          TasksCompanion.insert(
            title: 'Submit Lab 4',
            deadline: Value(DateTime(2026, 12, 30, 17, 0)),
            startsAt: Value(DateTime(2026, 12, 30, 16, 0)),
            priority: const Value('high'),
          ),
        );
    await db
        .into(db.ideas)
        .insert(
          IdeasCompanion.insert(
            title: 'Offline Study Timer',
            category: const Value('App'),
            priority: const Value('high'),
            status: const Value('in_progress'),
          ),
        );
    await db
        .into(db.moodEntries)
        .insert(
          MoodEntriesCompanion.insert(
            moodCategory: 'Energetic',
            favouriteMessage: const Value('Keep going!'),
          ),
        );
    await db
        .into(db.settings)
        .insert(
          SettingsCompanion.insert(
            key: 'min_attendance_threshold',
            value: '80',
          ),
        );
  }

  test('exports and restores all 10 tables preserving IDs and nulls', () async {
    await seedAllTables(sourceDb);
    final exported = await BackupRepository(sourceDb).exportJson();

    // Seed target with unrelated data that should be replaced on restore.
    await targetDb
        .into(targetDb.subjects)
        .insert(SubjectsCompanion.insert(name: 'Old Subject'));

    final summary = await BackupRepository(targetDb).restoreFromJson(exported);
    expect(summary.subjects, 2);
    expect(summary.timetableEntries, 1);
    expect(summary.timetableExceptions, 1);
    expect(summary.attendanceRecords, 1);
    expect(summary.notes, 1);
    expect(summary.noteImages, 1);
    expect(summary.tasks, 1);
    expect(summary.ideas, 1);
    expect(summary.moodEntries, 1);
    expect(summary.settings, 1);

    final subjects = await targetDb.select(targetDb.subjects).get();
    expect(subjects.map((s) => s.name), ['Algorithms', 'DBMS']);
    expect(subjects[0].attendanceThreshold, isNull);
    expect(subjects[1].attendanceThreshold, 75.0);

    final settings = await targetDb.select(targetDb.settings).get();
    expect(settings.single.value, '80');

    final noteImages = await targetDb.select(targetDb.noteImages).get();
    expect(noteImages.single.filePath, '/app/note_images/bfs.png');
  });

  test('rejects invalid JSON, wrong app id, newer schema, missing table', () {
    final repo = BackupRepository(sourceDb);

    expect(
      () => repo.parseAndValidate('not json{'),
      throwsA(isA<BackupFormatException>()),
    );

    expect(
      () => repo.parseAndValidate(jsonEncode({'app': 'other_app'})),
      throwsA(isA<BackupFormatException>()),
    );

    expect(
      () => repo.parseAndValidate(
        jsonEncode({
          'app': kBackupAppId,
          'formatVersion': kBackupFormatVersion,
          'schemaVersion': kAppDatabaseSchemaVersion + 1,
          'tables': <String, Object?>{},
        }),
      ),
      throwsA(isA<BackupFormatException>()),
    );

    expect(
      () => repo.parseAndValidate(
        jsonEncode({
          'app': kBackupAppId,
          'formatVersion': kBackupFormatVersion,
          'schemaVersion': kAppDatabaseSchemaVersion,
          'tables': <String, Object?>{'subjects': <Object?>[]},
        }),
      ),
      throwsA(isA<BackupFormatException>()),
    );
  });

  test('rolls back and preserves existing data if restore fails', () async {
    await targetDb
        .into(targetDb.subjects)
        .insert(SubjectsCompanion.insert(name: 'Keep Me'));

    // Structurally valid JSON, but references a non-existent subjectId (999)
    // so SQLite foreign-key enforcement rejects the insert inside the tx.
    final badBackup = await BackupRepository(sourceDb).exportJson();
    final map = jsonDecode(badBackup) as Map<String, dynamic>;
    final tables = map['tables'] as Map<String, dynamic>;
    tables['timetable_entries'] = [
      {
        'id': 1,
        'dayOfWeek': 1,
        'subjectId': 999,
        'startTimeMinutes': 540,
        'endTimeMinutes': 600,
        'isLab': false,
        'isActive': true,
      },
    ];

    await expectLater(
      () => BackupRepository(targetDb).restoreFromJson(jsonEncode(map)),
      throwsA(anything),
    );

    final subjects = await targetDb.select(targetDb.subjects).get();
    expect(subjects.map((s) => s.name), ['Keep Me']);
  });
}
