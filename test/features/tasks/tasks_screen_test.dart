import 'package:drift/native.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_provider.dart';
import 'package:dude/core/theme/app_theme.dart';
import 'package:dude/features/tasks/tasks_screen.dart';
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

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets(
    'creates task, toggles completion, filters pending/completed, and deletes',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: TasksScreen(onBack: () {}),
          ),
        ),
      );
      await _settle(tester);

      expect(find.text('No pending tasks'), findsOneWidget);

      // Create a High-priority task.
      await tester.tap(find.text('New Task'));
      await _settle(tester);

      final fields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(fields.at(0), 'Prepare demo slides');
      await tester.enterText(fields.at(1), 'Keep it pastel and minimal');
      await tester.tap(find.widgetWithText(FilledButton, 'Add'));
      await _settle(tester);

      expect(find.text('Prepare demo slides'), findsOneWidget);
      expect(find.text('Medium'), findsOneWidget);

      // Mark complete -> moves out of Pending into Completed.
      await tester.tap(find.byType(Checkbox));
      await _settle(tester);
      expect(find.text('No pending tasks'), findsOneWidget);

      await tester.tap(find.text('Completed'));
      await _settle(tester);
      expect(find.text('Prepare demo slides'), findsOneWidget);

      // Delete with confirmation.
      await tester.tap(find.byTooltip('Delete task'));
      await _settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await _settle(tester);
      expect(find.text('No completed tasks yet'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );

  testWidgets('adds a task with a start and end time on a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(340, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: TasksScreen(onBack: () {}),
        ),
      ),
    );
    await _settle(tester);
    await tester.tap(find.text('New Task'));
    await _settle(tester);
    await tester.enterText(
      find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextFormField),
          )
          .first,
      'Java revise',
    );

    Future<void> enterTime(String button, String hour, String minute) async {
      await tester.ensureVisible(find.text(button));
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.keyboard_outlined));
      await tester.pumpAndSettle();
      final boxes = find.descendant(
        of: find.byType(TimePickerDialog),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(boxes.at(0), hour);
      await tester.enterText(boxes.at(1), minute);
      await tester.tap(find.text(int.parse(hour) == 12 ? 'PM' : 'AM'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

    await enterTime('Start time', '11', '30');
    expect(find.text('From 11:30 AM'), findsOneWidget);
    // The end is filled in an hour later and can be changed.
    expect(find.text('To 12:30 PM'), findsOneWidget);
    await enterTime('To 12:30 PM', '12', '45');
    expect(find.text('To 12:45 PM'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await _settle(tester);
    expect(find.text('Today, 11:30 AM – 12:45 PM'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
