import 'package:dude/app/app.dart';
import 'package:dude/app/router/app_router.dart';
import 'package:dude/app/router/app_routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('AppRouter & bottom navigation', () {
    testWidgets('switches across all 5 bottom navigation destinations', (
      tester,
    ) async {
      final router = AppRouter.createRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(DudeApp(router: router));
      await tester.pumpAndSettle();

      NavigationBar navBar() =>
          tester.widget<NavigationBar>(find.byType(NavigationBar));

      expect(navBar().selectedIndex, 0);
      expect(find.text("Today's Schedule"), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Schedule'),
        ),
      );
      await tester.pumpAndSettle();
      expect(navBar().selectedIndex, 1);
      expect(find.text('Your timetable lives here'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Attendance'),
        ),
      );
      await tester.pumpAndSettle();
      expect(navBar().selectedIndex, 2);
      expect(find.text('Track attendance effortlessly'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Notes'),
        ),
      );
      await tester.pumpAndSettle();
      expect(navBar().selectedIndex, 3);
      expect(find.text('A quiet space for your notes'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('More'),
        ),
      );
      await tester.pumpAndSettle();
      expect(navBar().selectedIndex, 4);
      expect(find.text('Explore Dude'), findsOneWidget);
    });

    testWidgets('preserves Today scroll position when switching tabs', (
      tester,
    ) async {
      final router = AppRouter.createRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(DudeApp(router: router));
      await tester.pumpAndSettle();

      final listFinder = find.byType(ListView).first;
      await tester.drag(listFinder, const Offset(0, -300));
      await tester.pumpAndSettle();
      final offsetBefore = tester
          .state<ScrollableState>(
            find.descendant(
              of: listFinder,
              matching: find.byType(Scrollable),
            ),
          )
          .position
          .pixels;
      expect(offsetBefore, greaterThan(0));

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Schedule'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Today'),
        ),
      );
      await tester.pumpAndSettle();

      final offsetAfter = tester
          .state<ScrollableState>(
            find.descendant(
              of: find.byType(ListView).first,
              matching: find.byType(Scrollable),
            ),
          )
          .position
          .pixels;
      expect(offsetAfter, closeTo(offsetBefore, 0.5));
    });

    testWidgets('More screen opens all 4 secondary screens and navigates back', (
      tester,
    ) async {
      final router = AppRouter.createRouter(
        initialLocation: AppRoutes.morePath,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(DudeApp(router: router));
      await tester.pumpAndSettle();

      final entries = [
        ('Tasks', 'Stay gently on top of deadlines'),
        ('Idea Vault', 'Save every spark before it fades'),
        ('MoodSpace', 'Check in with how you feel'),
        ('Settings', 'Make Dude feel like yours'),
      ];

      for (final (title, heading) in entries) {
        await tester.ensureVisible(find.text(title));
        await tester.tap(find.text(title));
        await tester.pumpAndSettle();

        expect(find.text(heading), findsOneWidget);

        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        expect(find.text('Explore Dude'), findsOneWidget);
      }
    });

    testWidgets('Today View all links navigate to matching destinations', (
      tester,
    ) async {
      final router = AppRouter.createRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(DudeApp(router: router));
      await tester.pumpAndSettle();

      Future<void> tapViewAllForSection(String sectionTitle) async {
        final header = find.text(sectionTitle);
        await tester.scrollUntilVisible(header, 250);
        await tester.ensureVisible(header);
        await tester.pumpAndSettle();

        final headerRow = find.ancestor(
          of: header,
          matching: find.byType(Row),
        );
        final viewAll = find.descendant(
          of: headerRow,
          matching: find.text('View all'),
        );
        await tester.ensureVisible(viewAll);
        await tester.tap(viewAll);
        await tester.pumpAndSettle();
      }

      // Schedule
      await tapViewAllForSection("Today's Schedule");
      expect(find.text('Your timetable lives here'), findsOneWidget);
      await tester.tap(find.text('Back to Today'));
      await tester.pumpAndSettle();

      // Attendance
      await tapViewAllForSection('Attendance Overview');
      expect(find.text('Track attendance effortlessly'), findsOneWidget);
      await tester.tap(find.text('Back to Today'));
      await tester.pumpAndSettle();

      // Tasks (pushed above shell)
      await tapViewAllForSection('Upcoming Tasks');
      expect(find.text('Stay gently on top of deadlines'), findsOneWidget);
      await tester.tap(find.text('Go Back'));
      await tester.pumpAndSettle();
      expect(find.text('Upcoming Tasks'), findsOneWidget);

      // Notes
      await tapViewAllForSection('Quick Notes');
      expect(find.text('A quiet space for your notes'), findsOneWidget);
    });

    testWidgets('deep-linked secondary route falls back cleanly to Today', (
      tester,
    ) async {
      final router = AppRouter.createRouter(
        initialLocation: AppRoutes.tasksPath,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(DudeApp(router: router));
      await tester.pumpAndSettle();

      expect(find.text('Stay gently on top of deadlines'), findsOneWidget);

      await tester.tap(find.text('Go Back'));
      await tester.pumpAndSettle();

      expect(find.text("Today's Schedule"), findsOneWidget);
    });

    testWidgets('renders cleanly across phone and tablet sizes with no overflow', (
      tester,
    ) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.devicePixelRatio = 1.0;

      for (final size in const [
        Size(320, 640),
        Size(390, 844),
        Size(800, 1280),
      ]) {
        tester.view.physicalSize = size;
        final router = AppRouter.createRouter();
        await tester.pumpWidget(DudeApp(key: ValueKey(size), router: router));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Today at $size');

        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text('More'),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'More at $size');

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        router.dispose();
      }
    });
  });
}
