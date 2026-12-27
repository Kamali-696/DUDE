import 'package:drift/drift.dart';

/// Current schema version for Dude's local SQLite database.
///
/// Bump this integer whenever tables or columns change, then add the
/// corresponding upgrade step inside [buildAppMigrationStrategy].
const int kAppDatabaseSchemaVersion = 2;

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
    },
    beforeOpen: (OpeningDetails details) async {
      await db.customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
