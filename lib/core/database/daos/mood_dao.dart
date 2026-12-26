import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/mood_entries_table.dart';

part 'mood_dao.g.dart';

/// Data Access Object for MoodSpace [MoodEntries].
@DriftAccessor(tables: [MoodEntries])
class MoodDao extends DatabaseAccessor<AppDatabase> with _$MoodDaoMixin {
  MoodDao(super.db);

  Future<int> insertMoodEntry(MoodEntriesCompanion entry) {
    return into(moodEntries).insert(entry);
  }

  Future<MoodEntry?> getMoodEntryById(int id) {
    return (select(moodEntries)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<List<MoodEntry>> getAllMoodEntries() {
    return (select(moodEntries)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  Future<bool> updateMoodEntry(MoodEntry entry) {
    return update(moodEntries).replace(entry);
  }

  Future<int> deleteMoodEntryById(int id) {
    return (delete(moodEntries)..where((t) => t.id.equals(id))).go();
  }
}
