import 'package:drift/drift.dart';

/// Current schema version for Dude's local SQLite database.
///
/// Bump this integer whenever tables or columns change, then add the
/// corresponding upgrade step inside [buildAppMigrationStrategy].
const int kAppDatabaseSchemaVersion = 1;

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
      // Schema v1 is the initial release. Future versions will add targeted
      // incremental steps here (e.g., `if (from < 2) { ... }`).
    },
    beforeOpen: (OpeningDetails details) async {
      await db.customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
