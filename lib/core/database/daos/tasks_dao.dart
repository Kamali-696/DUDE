import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/tasks_table.dart';

part 'tasks_dao.g.dart';

/// Data Access Object for managing [Tasks].
@DriftAccessor(tables: [Tasks])
class TasksDao extends DatabaseAccessor<AppDatabase> with _$TasksDaoMixin {
  TasksDao(super.db);

  Future<int> insertTask(TasksCompanion task) {
    return into(tasks).insert(task);
  }

  Future<Task?> getTaskById(int id) {
    return (select(tasks)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<Task>> getAllTasks({bool includeArchived = false}) {
    final query = select(tasks)
      ..orderBy([
        (t) => OrderingTerm.asc(t.isCompleted),
        (t) => OrderingTerm.asc(t.deadline, nulls: NullsOrder.last),
        (t) => OrderingTerm.desc(t.createdAt),
      ]);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(false));
    }
    return query.get();
  }

  Stream<List<Task>> watchAllTasks({bool includeArchived = false}) {
    final query = select(tasks)
      ..orderBy([
        (t) => OrderingTerm.asc(t.isCompleted),
        (t) => OrderingTerm.asc(t.deadline, nulls: NullsOrder.last),
        (t) => OrderingTerm.desc(t.createdAt),
      ]);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(false));
    }
    return query.watch();
  }

  Future<bool> updateTask(Task task) {
    return update(tasks).replace(task);
  }

  Future<int> setCompleted(int id, {required bool isCompleted}) {
    return (update(tasks)..where((t) => t.id.equals(id))).write(
      TasksCompanion(isCompleted: Value(isCompleted)),
    );
  }

  Future<int> setArchived(int id, {required bool archived}) {
    return (update(tasks)..where((t) => t.id.equals(id))).write(
      TasksCompanion(isArchived: Value(archived)),
    );
  }

  Future<int> deleteTaskById(int id) {
    return (delete(tasks)..where((t) => t.id.equals(id))).go();
  }
}
