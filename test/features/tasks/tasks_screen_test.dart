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
}
