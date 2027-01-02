import 'package:drift/native.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_constants.dart';
import 'package:dude/core/database/database_provider.dart';
import 'package:dude/core/theme/app_theme.dart';
import 'package:dude/features/attendance/data/attendance_repository.dart';
import 'package:dude/features/attendance/providers/attendance_providers.dart';
import 'package:dude/features/schedule/data/holidays.dart';
import 'package:dude/features/schedule/data/schedule_repository.dart';
import 'package:dude/features/schedule/schedule_screen.dart';
import 'package:dude/features/today/providers/today_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;
  late ScheduleRepository schedule;
  late HolidaysRepository holidays;
  late int maths;
  final saturday = DateTime(2027, 1, 9);

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    schedule = ScheduleRepository(db);
    holidays = HolidaysRepository(db);
    maths = await schedule.createSubject(name: 'Maths');
    await schedule.createTimetableEntry(
      dayOfWeek: 6,
      subjectId: maths,
      startTimeMinutes: 540,
      endTimeMinutes: 600,
    );
  });
  tearDown(() => db.close());

  /// Keeps reading [provider] until it has a value.
  Future<T> settled<T>(
    ProviderContainer container,
    Provider<AsyncValue<T>> provider,
  ) async {
    final sub = container.listen(provider, (_, _) {});
    for (var i = 0; i < 200; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      if (sub.read().hasValue && i > 5) break;
    }
    return sub.read().requireValue;
  }

  ProviderContainer containerOn(DateTime today) {
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        todayDateProvider.overrideWithValue(today),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('saves weekly days off and dated breaks', () async {
    await Future.wait([
      holidays.setWeekday(6, isOff: true),
      holidays.setWeekday(7, isOff: true),
    ]);
    final diwali = Holiday(
      name: 'Diwali',
      start: DateTime(2027, 10, 28),
      end: DateTime(2027, 10, 30),
    );
    await holidays.saveBreak(diwali);

    var calendar = await holidays.load();
    expect(calendar.weekdays, {6, 7});
    expect(calendar.nameFor(DateTime(2027, 10, 27)), isNull);
    expect(calendar.nameFor(DateTime(2027, 10, 28)), 'Diwali');
    expect(calendar.nameFor(DateTime(2027, 10, 30, 23, 59)), 'Diwali');
    expect(calendar.nameFor(saturday), 'Weekly day off');

    await holidays.saveBreak(
      Holiday(name: 'Deepavali', start: diwali.start, end: diwali.start),
      replacing: diwali,
    );
    calendar = await holidays.load();
    expect(calendar.breaks.single.name, 'Deepavali');
    await holidays.deleteBreak(calendar.breaks.single);
    await holidays.setWeekday(6, isOff: false);
    calendar = await holidays.load();
    expect(calendar.breaks, isEmpty);
    expect(calendar.weekdays, {7});
  });

  test('damaged data falls back to no holidays', () {
    expect(HolidayCalendar.decode('{oops').isHoliday(saturday), isFalse);
  });

  test('a day off hides its classes until it is switched back', () async {
    await holidays.setWeekday(6, isOff: true);
    expect(await schedule.getEffectiveScheduleForDate(saturday), isEmpty);
    expect(
      await settled(containerOn(saturday), todayEffectiveScheduleProvider),
      isEmpty,
    );
    final days = await settled(containerOn(saturday), upcomingDaysProvider);
    expect(days.first.holiday, 'Weekly day off');
    expect(days.first.sessions, isEmpty);
    expect(days[1].holiday, isNull);

    await holidays.setWeekday(6, isOff: false);
    expect(await schedule.getEffectiveScheduleForDate(saturday), hasLength(1));
  });

  test('an extra class can be added on a day off', () async {
    await holidays.setWeekday(6, isOff: true);
    // Same time as the hidden Maths period, which must not get in the way.
    await schedule.createException(
      date: saturday,
      exceptionType: TimetableExceptionType.extra,
      subjectId: maths,
      startTimeMinutes: 540,
      endTimeMinutes: 600,
    );
    final sessions = await schedule.getEffectiveScheduleForDate(saturday);
    expect(sessions.single.sourceType, TimetableExceptionType.extra);
  });

  test('attendance keeps marks made before the day became a holiday', () async {
    final session = (await schedule.getEffectiveScheduleForDate(saturday))
        .single;
    await AttendanceRepository(db)
        .markAttendance(date: saturday, session: session, status: 'present');
    await holidays.setWeekday(6, isOff: true);

    final container = containerOn(saturday);
    container.read(selectedAttendanceDateProvider.notifier).select(saturday);
    expect(
      await settled(container, attendanceEffectiveScheduleProvider),
      hasLength(1),
    );

    // The next Saturday has no marks, so there is nothing to show.
    final other = containerOn(saturday);
    other
        .read(selectedAttendanceDateProvider.notifier)
        .select(DateTime(2027, 1, 16));
    expect(await settled(other, attendanceEffectiveScheduleProvider), isEmpty);
  });

  testWidgets('choosing holidays in Schedule on a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(330, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: ScheduleScreen(onOpenSubjects: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sat').first);
    await tester.pumpAndSettle();
    expect(find.text('Maths'), findsOneWidget);

    final chip = find.byKey(const ValueKey('day-off-6'));
    await tester.scrollUntilVisible(
      chip,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(chip).selected, isTrue);

    await tester.ensureVisible(find.text('Add holiday'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add holiday'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      ),
      'Diwali',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();
    expect(find.text('Diwali'), findsOneWidget);

    await tester.ensureVisible(find.byTooltip('Delete Diwali'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete Diwali'));
    await tester.pumpAndSettle();
    expect(find.text('Diwali'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Diwali'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(find.textContaining('Holiday, no classes.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
