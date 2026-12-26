// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mood_dao.dart';

// ignore_for_file: type=lint
mixin _$MoodDaoMixin on DatabaseAccessor<AppDatabase> {
  $MoodEntriesTable get moodEntries => attachedDatabase.moodEntries;
  MoodDaoManager get managers => MoodDaoManager(this);
}

class MoodDaoManager {
  final _$MoodDaoMixin _db;
  MoodDaoManager(this._db);
  $$MoodEntriesTableTableManager get moodEntries =>
      $$MoodEntriesTableTableManager(_db.attachedDatabase, _db.moodEntries);
}
