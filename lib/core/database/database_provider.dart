import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// Shared application database provider with automatic disposal.
///
/// Tests can override this provider with an in-memory [AppDatabase.forTesting]
/// instance so UI and provider tests never touch the real SQLite file.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
