import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../data/tasks_repository.dart';

/// Repository provider backed by the shared [appDatabaseProvider].
final tasksRepositoryProvider = Provider<TasksRepository>((ref) {
  return TasksRepository(ref.watch(appDatabaseProvider));
});

/// Selected filter (`Pending`, `Completed`, or `All`) on the Tasks screen.
class TaskFilterNotifier extends Notifier<TaskFilter> {
  @override
  TaskFilter build() => TaskFilter.pending;

  void select(TaskFilter filter) {
    state = filter;
  }
}

final taskFilterProvider = NotifierProvider<TaskFilterNotifier, TaskFilter>(
  TaskFilterNotifier.new,
);

/// Reactive stream of all non-archived tasks.
final allTasksProvider = StreamProvider<List<Task>>((ref) {
  return ref.watch(tasksRepositoryProvider).watchAllTasks();
});

/// Filtered list of tasks matching [taskFilterProvider].
final filteredTasksProvider = Provider<AsyncValue<List<Task>>>((ref) {
  final tasksAsync = ref.watch(allTasksProvider);
  final filter = ref.watch(taskFilterProvider);
  return tasksAsync.whenData(
    (tasks) => TasksRepository.filterTasks(tasks, filter),
  );
});
