import 'package:drift/native.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_constants.dart';
import 'package:dude/core/database/database_provider.dart';
import 'package:dude/core/theme/app_theme.dart';
import 'package:dude/features/attendance/attendance_screen.dart';
import 'package:dude/features/attendance/providers/attendance_providers.dart';
import 'package:dude/features/schedule/data/schedule_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FixedDateNotifier extends SelectedAttendanceDateNotifier {
  _FixedDateNotifier(this._initial);
  final DateTime _initial;

  @override
  DateTime build() => _initial;
}

void main() {
  late AppDatabase db;
  late ScheduleRepository scheduleRepo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    scheduleRepo = ScheduleRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets(
    'AttendanceScreen shows effective classes, marks status, and updates %',
    (tester) async {
      final date = DateTime(2026, 12, 28); // Monday (1)
      final mathId = await scheduleRepo.createSubject(name: 'Math');
      final cancelledId = await scheduleRepo.createSubject(name: 'History');

      await scheduleRepo.createTimetableEntry(
        dayOfWeek: 1,
        subjectId: mathId,
        startTimeMinutes: 9 * 60,
        endTimeMinutes: 10 * 60,
      );
      final historySlot = await scheduleRepo.createTimetableEntry(
        dayOfWeek: 1,
        subjectId: cancelledId,
        startTimeMinutes: 11 * 60,
        endTimeMinutes: 12 * 60,
      );
      await scheduleRepo.createException(
        date: date,
        exceptionType: TimetableExceptionType.cancelled,
        timetableEntryId: historySlot,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            selectedAttendanceDateProvider.overrideWith(
              () => _FixedDateNotifier(date),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            home: const AttendanceScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 250));

      // Cancelled History slot is excluded from Daily Classes.
      expect(find.text('Math'), findsWidgets);
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('—'), findsWidgets);

      // Mark Present and verify live percentage update.
      await tester.tap(find.widgetWithText(ChoiceChip, 'Present'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('100.0%'), findsWidgets);
      expect(find.text('Present: 1'), findsOneWidget);

      // Switch to Absent and verify live percentage update.
      await tester.tap(find.widgetWithText(ChoiceChip, 'Absent'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('0.0%'), findsWidgets);
      expect(find.text('Absent: 1'), findsOneWidget);

      // Unmount and flush Drift timer before closing DB.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );
}
