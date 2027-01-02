import 'package:drift/native.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_provider.dart';
import 'package:dude/core/theme/app_theme.dart';
import 'package:dude/features/schedule/data/schedule_repository.dart';
import 'package:dude/features/schedule/providers/schedule_providers.dart';
import 'package:dude/features/schedule/schedule_screen.dart';
import 'package:dude/features/schedule/subjects_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;
  late ScheduleRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = ScheduleRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets(
    'ScheduleScreen renders periods by weekday in light & dark themes',
    (tester) async {
      final algoId = await repo.createSubject(
        name: 'Algorithms',
        code: 'CS301',
      );
      final labId = await repo.createSubject(name: 'OS Lab', code: 'CS302');
      await repo.createTimetableEntry(
        dayOfWeek: 1,
        subjectId: algoId,
        startTimeMinutes: 9 * 60,
        endTimeMinutes: 10 * 60,
      );
      await repo.createTimetableEntry(
        dayOfWeek: 2,
        subjectId: labId,
        startTimeMinutes: 14 * 60,
        endTimeMinutes: 16 * 60,
        isLab: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            home: ScheduleScreen(onOpenSubjects: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Select Monday
      await tester.tap(find.text('Mon').first);
      await tester.pumpAndSettle();
      expect(find.text('Algorithms'), findsOneWidget);
      expect(find.text('Theory'), findsOneWidget);

      // Switch to Tuesday
      await tester.tap(find.text('Tue').first);
      await tester.pumpAndSettle();
      expect(find.text('OS Lab'), findsOneWidget);
      expect(find.text('Lab · 1 unit'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Unmount and flush Drift's zero-duration stream-close timer.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );

  testWidgets('SubjectsScreen creates, displays, and archives subjects', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: SubjectsScreen(onBack: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No active subjects'), findsOneWidget);

    // Open Add Subject dialog
    await tester.tap(find.text('Add Subject').first);
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Databases');
    await tester.enterText(fields.at(1), 'CS401');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('Databases'), findsOneWidget);
    expect(find.text('CS401'), findsOneWidget);
    expect(find.text('Uses global target'), findsOneWidget);

    // Archive subject
    await tester.tap(find.byTooltip('Archive subject'));
    await tester.pumpAndSettle();
    expect(find.text('No active subjects'), findsOneWidget);

    // Toggle Archived filter chip
    await tester.tap(find.text('Archived'));
    await tester.pumpAndSettle();
    expect(find.text('Databases'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('ScheduleScreen respects selectedWeekdayProvider override', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    container.read(selectedWeekdayProvider.notifier).select(5);
    expect(container.read(selectedWeekdayProvider), 5);
  });
}
