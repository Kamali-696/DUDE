import 'package:drift/drift.dart';

/// Current schema version for Dude's local SQLite database.
///
/// Bump this integer whenever tables or columns change, then add the
/// corresponding upgrade step inside [buildAppMigrationStrategy].
const int kAppDatabaseSchemaVersion = 4;

/// Builds Drift's [MigrationStrategy] with foreign-key enforcement enabled.
///
/// SQLite disables foreign-key checks by default on every new connection, so
/// running `PRAGMA foreign_keys = ON` in [beforeOpen] guarantees all
/// `RESTRICT` and `CASCADE` rules actually execute at runtime.
MigrationStrategy buildAppMigrationStrategy(GeneratedDatabase db) {
  return MigrationStrategy(
    onCreate: (Migrator migrator) async {
      await migrator.createAll();
    },
    onUpgrade: (Migrator migrator, int from, int to) async {
      if (from < 2) {
        // Safe additive upgrade: existing tasks default to 'medium' priority.
        await db.customStatement(
          "ALTER TABLE tasks ADD COLUMN priority TEXT NOT NULL DEFAULT 'medium' "
          "CHECK (priority IN ('low', 'medium', 'high'))",
        );
      }
      if (from < 3) {
        // Rebuild `subjects` so `attendance_threshold` is nullable:
        // NULL = follow global Settings default; non-null = explicit override.
        await db.customStatement('PRAGMA foreign_keys = OFF');
        await db.customStatement('''
          CREATE TABLE subjects_v3 (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            code TEXT NULL,
            attendance_threshold REAL NULL,
            is_archived INTEGER NOT NULL DEFAULT 0 CHECK (is_archived IN (0, 1)),
            CHECK (length(trim(name)) > 0),
            CHECK (attendance_threshold IS NULL OR (attendance_threshold >= 0 AND attendance_threshold <= 100))
          )
        ''');
        await db.customStatement('''
          INSERT INTO subjects_v3 (id, name, code, attendance_threshold, is_archived)
          SELECT id, name, code,
                 CASE WHEN attendance_threshold = 75.0 THEN NULL ELSE attendance_threshold END,
                 is_archived
          FROM subjects
        ''');
        await db.customStatement('DROP TABLE subjects');
        await db.customStatement('ALTER TABLE subjects_v3 RENAME TO subjects');
        await db.customStatement('PRAGMA foreign_keys = ON');
      }
      if (from < 4) {
        // Safe additive upgrade: existing tasks have no start time.
        await db.customStatement(
          'ALTER TABLE tasks ADD COLUMN starts_at INTEGER NULL',
        );
      }
    },
    beforeOpen: (OpeningDetails details) async {
      await db.customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
