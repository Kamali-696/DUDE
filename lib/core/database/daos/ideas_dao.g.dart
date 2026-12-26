// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ideas_dao.dart';

// ignore_for_file: type=lint
mixin _$IdeasDaoMixin on DatabaseAccessor<AppDatabase> {
  $IdeasTable get ideas => attachedDatabase.ideas;
  IdeasDaoManager get managers => IdeasDaoManager(this);
}

class IdeasDaoManager {
  final _$IdeasDaoMixin _db;
  IdeasDaoManager(this._db);
  $$IdeasTableTableManager get ideas =>
      $$IdeasTableTableManager(_db.attachedDatabase, _db.ideas);
}
