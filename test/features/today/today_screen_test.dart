import 'package:dude/core/theme/app_theme.dart';
import 'package:dude/features/today/data/today_sample_data.dart';
import 'package:dude/features/today/today_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget buildToday({
    Brightness brightness = Brightness.light,
    DateTime? now,
    VoidCallback? onOpenSchedule,
    VoidCallback? onOpenAttendance,
    VoidCallback? onOpenTasks,
    VoidCallback? onOpenNotes,
  }) {
    return MaterialApp(
      theme: brightness == Brightness.light
          ? AppTheme.lightTheme
          : AppTheme.darkTheme,
      home: TodayScreen(
        now: now ?? DateTime(2026, 12, 24, 9, 30),
        onOpenSchedule: onOpenSchedule ?? () {},
        onOpenAttendance: onOpenAttendance ?? () {},
        onOpenTasks: onOpenTasks ?? () {},
        onOpenNotes: onOpenNotes ?? () {},
      ),
    );
  }

  testWidgets('renders greeting, date, motivation, and all sample sections', (
    tester,
  ) async {
    await tester.pumpWidget(buildToday(now: DateTime(2026, 12, 24, 9, 30)));
    await tester.pumpAndSettle();

    expect(find.text('Good morning!'), findsOneWidget);
    expect(find.text('Thursday, Dec 24'), findsOneWidget);
    expect(find.text(TodaySampleData.motivationalQuote), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Attendance Overview'), 300);
    expect(find.text('92%'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Upcoming Tasks'), 300);
    expect(find.text('Review Flutter layout notes'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Quick Notes'), 300);
    expect(find.text('Quick study plan'), findsOneWidget);
  });

  testWidgets('shows afternoon and evening greetings based on hour', (
    tester,
  ) async {
    await tester.pumpWidget(buildToday(now: DateTime(2026, 12, 24, 14, 0)));
    await tester.pumpAndSettle();
    expect(find.text('Good afternoon!'), findsOneWidget);

    await tester.pumpWidget(buildToday(now: DateTime(2026, 12, 24, 19, 0)));
    await tester.pumpAndSettle();
    expect(find.text('Good evening!'), findsOneWidget);
  });

  testWidgets('renders Today dashboard cleanly in dark theme', (tester) async {
    await tester.pumpWidget(buildToday(brightness: Brightness.dark));
    await tester.pumpAndSettle();

    expect(find.text('Good morning!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('invokes section View all callbacks', (tester) async {
    var scheduleTapped = false;
    var attendanceTapped = false;
    var tasksTapped = false;
    var notesTapped = false;

    await tester.pumpWidget(
      buildToday(
        onOpenSchedule: () => scheduleTapped = true,
        onOpenAttendance: () => attendanceTapped = true,
        onOpenTasks: () => tasksTapped = true,
        onOpenNotes: () => notesTapped = true,
      ),
    );
    await tester.pumpAndSettle();

    Future<void> tapViewAllForSection(String sectionTitle) async {
      final header = find.text(sectionTitle);
      await tester.scrollUntilVisible(header, 250);
      await tester.ensureVisible(header);
      await tester.pumpAndSettle();
      final headerRow = find.ancestor(of: header, matching: find.byType(Row));
      final viewAll = find.descendant(
        of: headerRow,
        matching: find.text('View all'),
      );
      await tester.ensureVisible(viewAll);
      await tester.tap(viewAll);
    }

    await tapViewAllForSection("Today's Schedule");
    expect(scheduleTapped, isTrue);

    await tapViewAllForSection('Attendance Overview');
    expect(attendanceTapped, isTrue);

    await tapViewAllForSection('Upcoming Tasks');
    expect(tasksTapped, isTrue);

    await tapViewAllForSection('Quick Notes');
    expect(notesTapped, isTrue);
  });
}
