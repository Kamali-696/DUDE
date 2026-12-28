import 'dart:io';

import 'package:drift/native.dart';
import 'package:dude/app/app.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_provider.dart';
import 'package:dude/features/attendance/data/attendance_repository.dart';
import 'package:dude/features/notifications/providers/notification_providers.dart';
import 'package:dude/features/schedule/data/schedule_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/noop_notification_client.dart';

void main() {
  test(
    'a period with attendance is deactivated on a background database',
    () async {
      final dir = Directory.systemTemp.createTempSync('dude_test');
      addTearDown(() => dir.deleteSync(recursive: true));
      // Same setup as the phone: a real file on another isolate.
      final db = AppDatabase.forTesting(
        NativeDatabase.createInBackground(File('${dir.path}/db.sqlite')),
      );
      final schedule = ScheduleRepository(db);
      final date = DateTime(2026, 12, 28);
      final entryId = await schedule.createTimetableEntry(
        dayOfWeek: date.weekday,
        subjectId: await schedule.createSubject(name: 'Math'),
        startTimeMinutes: 540,
        endTimeMinutes: 600,
      );
      await AttendanceRepository(db).markAttendance(
        date: date,
        session: (await schedule.getEffectiveScheduleForDate(date)).single,
        status: 'present',
      );

      expect(
        await schedule.deleteTimetableEntry(entryId),
        DeletePeriodOutcome.deactivated,
      );
      expect(await db.select(db.attendanceRecords).get(), hasLength(1));
      await db.close();
    },
  );

  group('in the app', () {
    late AppDatabase db;
    late ScheduleRepository schedule;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      schedule = ScheduleRepository(db);
    });
    tearDown(() => db.close());

    Future<void> pumpApp(WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            localNotificationClientProvider.overrideWithValue(
              NoopNotificationClient(),
            ),
          ],
          child: const DudeApp(),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tapVisible(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> unmount(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    }

    Future<void> addMath(int weekday) async {
      await schedule.createTimetableEntry(
        dayOfWeek: weekday,
        subjectId: await schedule.createSubject(name: 'Math'),
        startTimeMinutes: 540,
        endTimeMinutes: 600,
      );
    }

    testWidgets('Schedule leads to marking, and a second tap undoes it', (
      tester,
    ) async {
      final now = DateTime.now();
      await addMath(now.weekday);
      await pumpApp(tester);
      await tester.tap(find.text('Schedule'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Mark attendance'));

      final present = find.widgetWithText(ChoiceChip, 'Present');
      await tapVisible(tester, present);
      final record = (await db.select(db.attendanceRecords).get()).single;
      expect(record.status, 'present');
      expect(record.date, ScheduleRepository.toIsoDate(now));
      expect(tester.widget<ChoiceChip>(present).selected, isTrue);

      await tapVisible(tester, present);
      expect(await db.select(db.attendanceRecords).get(), isEmpty);
      expect(tester.widget<ChoiceChip>(present).selected, isFalse);
      await unmount(tester);
    });

    testWidgets('a day without classes offers the last class day', (
      tester,
    ) async {
      final now = DateTime.now();
      final yesterday = DateTime(now.year, now.month, now.day - 1);
      await addMath(yesterday.weekday);
      await pumpApp(tester);
      await tester.tap(find.text('Attendance'));
      await tester.pumpAndSettle();
      expect(find.text('No classes scheduled'), findsOneWidget);
      expect(find.text('Add a class'), findsOneWidget);

      await tapVisible(tester, find.textContaining('Go to '));
      await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Absent'));
      final record = (await db.select(db.attendanceRecords).get()).single;
      expect(record.date, ScheduleRepository.toIsoDate(yesterday));
      await unmount(tester);
    });

    testWidgets('a failed save is shown', (tester) async {
      await addMath(DateTime.now().weekday);
      await pumpApp(tester);
      await db.customStatement(
        'CREATE TRIGGER block_marks BEFORE INSERT ON attendance_records '
        "BEGIN SELECT RAISE(ABORT, 'blocked'); END",
      );
      await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Present'));
      expect(find.textContaining('Could not save attendance'), findsOneWidget);
      await unmount(tester);
    });
  });
}
