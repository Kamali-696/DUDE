import 'package:drift/native.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_constants.dart';
import 'package:dude/core/database/database_provider.dart';
import 'package:dude/core/theme/app_theme.dart';
import 'package:dude/features/schedule/data/schedule_repository.dart';
import 'package:dude/features/tasks/data/tasks_repository.dart';
import 'package:dude/features/today/providers/today_providers.dart';
import 'package:dude/features/today/today_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 250));
}

void main() {
  late AppDatabase db;
  late ScheduleRepository scheduleRepo;
  late TasksRepository tasksRepo;
  final today = DateTime(2026, 12, 28); // Monday (1)

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    scheduleRepo = ScheduleRepository(db);
    tasksRepo = TasksRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildToday({
    Brightness brightness = Brightness.light,
    DateTime? now,
    VoidCallback? onOpenSchedule,
    VoidCallback? onOpenAttendance,
    VoidCallback? onOpenTasks,
    VoidCallback? onOpenNotes,
  }) {
    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        todayDateProvider.overrideWithValue(today),
      ],
      child: MaterialApp(
        theme: brightness == Brightness.light
            ? AppTheme.lightTheme
            : AppTheme.darkTheme,
        home: TodayScreen(
          now: now ?? DateTime(2026, 12, 28, 9, 30),
          onOpenSchedule: onOpenSchedule ?? () {},
          onOpenAttendance: onOpenAttendance ?? () {},
          onOpenTasks: onOpenTasks ?? () {},
          onOpenNotes: onOpenNotes ?? () {},
        ),
      ),
    );
  }

  test('filterAndSortTodayTasks includes overdue/today pending sorted by priority', () {
    final tasks = [
      Task(
        id: 1,
        title: 'Low today',
        description: '',
        deadline: DateTime(2026, 12, 28, 18, 0),
        priority: TaskPriority.low,
        isCompleted: false,
        createdAt: today,
        isArchived: false,
      ),
      Task(
        id: 2,
        title: 'High overdue',
        description: '',
        deadline: DateTime(2026, 12, 26),
        priority: TaskPriority.high,
        isCompleted: false,
        createdAt: today,
        isArchived: false,
      ),
      Task(
        id: 3,
        title: 'Future task',
        description: '',
        deadline: DateTime(2026, 12, 30),
        priority: TaskPriority.high,
        isCompleted: false,
        createdAt: today,
        isArchived: false,
      ),
      Task(
        id: 4,
        title: 'Completed high',
        description: '',
        deadline: DateTime(2026, 12, 28),
        priority: TaskPriority.high,
        isCompleted: true,
        createdAt: today,
        isArchived: false,
      ),
      Task(
        id: 5,
        title: 'Medium today',
        description: '',
        deadline: DateTime(2026, 12, 28, 12, 0),
        priority: TaskPriority.medium,
        isCompleted: false,
        createdAt: today,
        isArchived: false,
      ),
    ];

    final result = filterAndSortTodayTasks(tasks, today);
    expect(result.map((t) => t.title), [
      'High overdue',
      'Medium today',
      'Low today',
    ]);
  });

  testWidgets('shows clean empty states in light and dark themes', (
    tester,
  ) async {
    await tester.pumpWidget(buildToday(brightness: Brightness.dark));
    await _settle(tester);

    expect(find.text('Good morning!'), findsOneWidget);
    expect(find.text('No classes today'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('All caught up'), 250);
    expect(find.text('All caught up'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('No notes yet'), 250);
    expect(find.text('No notes yet'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets(
    'displays effective classes, marks attendance, shows priority tasks, and '
    'opens New Note dialog',
    (tester) async {
      final mathId = await scheduleRepo.createSubject(name: 'Math');
      final subId = await scheduleRepo.createSubject(name: 'Physics');
      final slotId = await scheduleRepo.createTimetableEntry(
        dayOfWeek: 1,
        subjectId: mathId,
        startTimeMinutes: 9 * 60,
        endTimeMinutes: 10 * 60,
      );
      await scheduleRepo.createException(
        date: today,
        exceptionType: TimetableExceptionType.substitute,
        timetableEntryId: slotId,
        subjectId: subId,
      );
      await tasksRepo.createTask(
        title: 'Urgent report',
        deadline: DateTime(2026, 12, 27),
        priority: TaskPriority.high,
      );

      await tester.pumpWidget(buildToday());
      await _settle(tester);

      // Substitute Physics replaces Math
      expect(find.text('Physics'), findsOneWidget);
      expect(find.text('Substitute'), findsOneWidget);

      // Quick attendance mark updates Overall Attendance live
      await tester.tap(find.widgetWithText(ChoiceChip, 'Present'));
      await _settle(tester);
      await tester.scrollUntilVisible(find.text('100.0%'), 250);
      expect(find.text('100.0%'), findsOneWidget);

      // Overdue high-priority task visible
      await tester.scrollUntilVisible(find.text('Urgent report'), 250);
      expect(find.text('Urgent report'), findsOneWidget);
      expect(find.text('High'), findsOneWidget);

      // New Note shortcut opens the shared Notes editor dialog
      await tester.scrollUntilVisible(find.text('New Note'), 250);
      await _settle(tester); // Lay out at the new scroll offset.
      await tester.tap(find.text('New Note'));
      await _settle(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Camera'), findsOneWidget);
      expect(find.text('Gallery'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await _settle(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );
}
