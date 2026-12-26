import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'daos/attendance_dao.dart';
import 'daos/ideas_dao.dart';
import 'daos/mood_dao.dart';
import 'daos/notes_dao.dart';
import 'daos/settings_dao.dart';
import 'daos/subjects_dao.dart';
import 'daos/tasks_dao.dart';
import 'daos/timetable_dao.dart';
import 'migrations/app_migrations.dart';
import 'tables/attendance_records_table.dart';
import 'tables/ideas_table.dart';
import 'tables/mood_entries_table.dart';
import 'tables/note_images_table.dart';
import 'tables/notes_table.dart';
import 'tables/settings_table.dart';
import 'tables/subjects_table.dart';
import 'tables/tasks_table.dart';
import 'tables/timetable_entries_table.dart';
import 'tables/timetable_exceptions_table.dart';

part 'app_database.g.dart';

/// Root Drift database registering all Dude tables and DAOs.
///
/// Uses [driftDatabase] from `drift_flutter` for offline local file storage in
/// production and accepts a custom [QueryExecutor] via [AppDatabase.forTesting]
/// for isolated in-memory tests. No sample or fake data is inserted here.
@DriftDatabase(
  tables: [
    Subjects,
    TimetableEntries,
    TimetableExceptions,
    AttendanceRecords,
    Notes,
    NoteImages,
    Tasks,
    Ideas,
    MoodEntries,
    Settings,
  ],
  daos: [
    SubjectsDao,
    TimetableDao,
    AttendanceDao,
    NotesDao,
    TasksDao,
    IdeasDao,
    MoodDao,
    SettingsDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Creates a database backed by a caller-supplied executor (e.g., in-memory
  /// `NativeDatabase.memory()` during unit tests).
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => kAppDatabaseSchemaVersion;

  @override
  MigrationStrategy get migration => buildAppMigrationStrategy(this);

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'dude_database');
  }
}
