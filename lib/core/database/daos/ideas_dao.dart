import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/ideas_table.dart';

part 'ideas_dao.g.dart';

/// Data Access Object for Idea Vault [Ideas].
@DriftAccessor(tables: [Ideas])
class IdeasDao extends DatabaseAccessor<AppDatabase> with _$IdeasDaoMixin {
  IdeasDao(super.db);

  Future<int> insertIdea(IdeasCompanion idea) {
    return into(ideas).insert(idea);
  }

  Future<Idea?> getIdeaById(int id) {
    return (select(ideas)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<Idea>> getAllIdeas({String? status, String? category}) {
    final query = select(ideas)
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    if (status != null) {
      query.where((t) => t.status.equals(status));
    }
    if (category != null) {
      query.where((t) => t.category.equals(category));
    }
    return query.get();
  }

  Stream<List<Idea>> watchAllIdeas() {
    return (select(
      ideas,
    )..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();
  }

  Future<bool> updateIdea(Idea idea) {
    return update(ideas).replace(idea);
  }

  Future<int> updateStatus(int id, String status) {
    return (update(ideas)..where((t) => t.id.equals(id))).write(
      IdeasCompanion(status: Value(status)),
    );
  }

  Future<int> deleteIdeaById(int id) {
    return (delete(ideas)..where((t) => t.id.equals(id))).go();
  }
}
