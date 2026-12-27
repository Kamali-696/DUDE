import 'package:drift/native.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_constants.dart';
import 'package:dude/features/tasks/data/tasks_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late TasksRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = TasksRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('creates, edits, toggles completion, and deletes tasks', () async {
    final due = DateTime(2027, 1, 5);
    final id = await repo.createTask(
      title: '  Submit OS Lab  ',
      description: '  Upload PDF report  ',
      deadline: due,
      priority: TaskPriority.high,
    );

    final created = await repo.getTaskById(id);
    expect(created, isNotNull);
    expect(created!.title, 'Submit OS Lab');
    expect(created.description, 'Upload PDF report');
    expect(created.deadline, due);
    expect(created.priority, TaskPriority.high);
    expect(created.isCompleted, isFalse);

    // Edit title, priority, and clear due date.
    await repo.updateTask(
      existing: created,
      title: 'Submit OS Lab v2',
      description: 'Final revision',
      deadline: null,
      priority: TaskPriority.low,
    );
    final updated = await repo.getTaskById(id);
    expect(updated!.title, 'Submit OS Lab v2');
    expect(updated.priority, TaskPriority.low);
    expect(updated.deadline, isNull);

    // Toggle completed -> pending -> delete.
    await repo.setCompleted(id, isCompleted: true);
    expect((await repo.getTaskById(id))!.isCompleted, isTrue);

    await repo.setCompleted(id, isCompleted: false);
    expect((await repo.getTaskById(id))!.isCompleted, isFalse);

    await repo.deleteTask(id);
    expect(await repo.getTaskById(id), isNull);
  });

  test('validates non-empty title and allowed priority values', () async {
    await expectLater(
      () => repo.createTask(title: '   '),
      throwsA(isA<TaskValidationException>()),
    );
    await expectLater(
      () => repo.createTask(title: 'Task', priority: 'urgent'),
      throwsA(isA<TaskValidationException>()),
    );
  });

  test('filters pending, completed, and all tasks accurately', () async {
    final id1 = await repo.createTask(title: 'Pending task');
    final id2 = await repo.createTask(
      title: 'Completed task',
      priority: TaskPriority.low,
    );
    await repo.setCompleted(id2, isCompleted: true);

    final all = await repo.watchAllTasks().first;
    expect(all, hasLength(2));
    expect(
      TasksRepository.filterTasks(all, TaskFilter.pending).map((t) => t.id),
      [id1],
    );
    expect(
      TasksRepository.filterTasks(all, TaskFilter.completed).map((t) => t.id),
      [id2],
    );
    expect(TasksRepository.filterTasks(all, TaskFilter.all), hasLength(2));
  });
}
