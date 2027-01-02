import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_constants.dart';

/// Filter options for viewing tasks.
enum TaskFilter { pending, completed, all }

/// User-friendly validation error thrown by [TasksRepository].
class TaskValidationException implements Exception {
  const TaskValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Coordinates local Task CRUD, completion toggling, priority validation,
/// and pending/completed filtering using [TasksDao].
class TasksRepository {
  TasksRepository(this._db);

  final AppDatabase _db;

  Stream<List<Task>> watchAllTasks({bool includeArchived = false}) {
    return _db.tasksDao.watchAllTasks(includeArchived: includeArchived);
  }

  Future<Task?> getTaskById(int id) {
    return _db.tasksDao.getTaskById(id);
  }

  Future<int> createTask({
    required String title,
    String description = '',
    DateTime? deadline,
    DateTime? startsAt,
    String priority = TaskPriority.medium,
  }) {
    final cleanTitle = _validate(
      title: title,
      priority: priority,
      deadline: deadline,
      startsAt: startsAt,
    );
    final cleanDescription = description.trim();

    return _db.tasksDao.insertTask(
      TasksCompanion.insert(
        title: cleanTitle,
        description: Value(cleanDescription),
        deadline: deadline == null ? const Value.absent() : Value(deadline),
        startsAt: Value(startsAt),
        priority: Value(priority),
      ),
    );
  }

  Future<void> updateTask({
    required Task existing,
    required String title,
    String description = '',
    DateTime? deadline,
    DateTime? startsAt,
    required String priority,
  }) {
    final cleanTitle = _validate(
      title: title,
      priority: priority,
      deadline: deadline,
      startsAt: startsAt,
    );
    final cleanDescription = description.trim();

    return _db.tasksDao.updateTask(
      existing.copyWith(
        title: cleanTitle,
        description: cleanDescription,
        deadline: Value(deadline),
        startsAt: Value(startsAt),
        priority: priority,
      ),
    );
  }

  Future<int> setCompleted(int id, {required bool isCompleted}) {
    return _db.tasksDao.setCompleted(id, isCompleted: isCompleted);
  }

  Future<int> deleteTask(int id) {
    return _db.tasksDao.deleteTaskById(id);
  }

  /// Filters tasks according to [filter].
  static List<Task> filterTasks(List<Task> tasks, TaskFilter filter) {
    return switch (filter) {
      TaskFilter.pending => tasks.where((t) => !t.isCompleted).toList(),
      TaskFilter.completed => tasks.where((t) => t.isCompleted).toList(),
      TaskFilter.all => tasks,
    };
  }

  String _validate({
    required String title,
    required String priority,
    DateTime? deadline,
    DateTime? startsAt,
  }) {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) {
      throw const TaskValidationException('Task title cannot be empty.');
    }
    if (!TaskPriority.all.contains(priority)) {
      throw TaskValidationException('Invalid priority: $priority');
    }
    if (startsAt != null &&
        (deadline == null ||
            !deadline.isAfter(startsAt) ||
            deadline.day != startsAt.day ||
            deadline.difference(startsAt).inHours >= 24)) {
      throw const TaskValidationException(
        'The end time must be after the start time, on the same day.',
      );
    }
    return cleanTitle;
  }
}
