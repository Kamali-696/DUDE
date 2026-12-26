import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/subjects_table.dart';

part 'subjects_dao.g.dart';

/// Data Access Object for managing academic [Subjects].
@DriftAccessor(tables: [Subjects])
class SubjectsDao extends DatabaseAccessor<AppDatabase>
    with _$SubjectsDaoMixin {
  SubjectsDao(super.db);

  Future<int> insertSubject(SubjectsCompanion entry) {
    return into(subjects).insert(entry);
  }

  Future<Subject?> getSubjectById(int id) {
    return (select(subjects)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<Subject>> getAllSubjects({bool includeArchived = false}) {
    final query = select(subjects)..orderBy([(t) => OrderingTerm.asc(t.name)]);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(false));
    }
    return query.get();
  }

  Stream<List<Subject>> watchSubjects({bool includeArchived = false}) {
    final query = select(subjects)..orderBy([(t) => OrderingTerm.asc(t.name)]);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(false));
    }
    return query.watch();
  }

  Future<bool> updateSubject(Subject subject) {
    return update(subjects).replace(subject);
  }

  Future<int> setArchived(int id, {required bool archived}) {
    return (update(subjects)..where((t) => t.id.equals(id))).write(
      SubjectsCompanion(isArchived: Value(archived)),
    );
  }

  /// Permanently removes a subject only when no timetable, attendance, or note
  /// references exist (enforced by SQLite `ON DELETE RESTRICT`).
  Future<int> deleteSubjectById(int id) {
    return (delete(subjects)..where((t) => t.id.equals(id))).go();
  }
}
