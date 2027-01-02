import 'package:drift/native.dart';
import 'package:dude/app/app.dart';
import 'package:dude/app/router/app_router.dart';
import 'package:dude/app/router/app_routes.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_provider.dart';
import 'package:dude/features/notes/notes_screen.dart';
import 'package:dude/features/notifications/providers/notification_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/noop_notification_client.dart';

Widget _buildTestApp({required AppDatabase db, GoRouter? router, Key? key}) {
  return ProviderScope(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      localNotificationClientProvider.overrideWithValue(
        NoopNotificationClient(),
      ),
    ],
    child: DudeApp(key: key, router: router),
  );
}

Future<void> _settle(WidgetTester tester) async {
  // Let Drift's async queries emit before settling animations.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 250));
}

Future<void> _disposeApp(
  WidgetTester tester,
  GoRouter router,
  AppDatabase db,
) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 1));
  router.dispose();
  await db.close();
}

void main() {
  group('AppRouter & bottom navigation', () {
    testWidgets('switches across all 5 bottom navigation destinations', (
      tester,
    ) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final router = AppRouter.createRouter();
      await tester.pumpWidget(_buildTestApp(db: db, router: router));
      await _settle(tester);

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
      await _settle(tester);
      expect(navBar().selectedIndex, 1);
      expect(find.text('Weekly Timetable'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Tasks'),
        ),
      );
      await _settle(tester);
      expect(navBar().selectedIndex, 2);
      expect(find.text('No pending tasks'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Attendance'),
        ),
      );
      await _settle(tester);
      expect(navBar().selectedIndex, 3);
      expect(find.text('Overall Attendance'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('More'),
        ),
      );
      await _settle(tester);
      expect(navBar().selectedIndex, 4);
      expect(find.text('Explore Dude'), findsOneWidget);

      await _disposeApp(tester, router, db);
    });

    testWidgets('preserves Today scroll position when switching tabs', (
      tester,
    ) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final router = AppRouter.createRouter();
      await tester.pumpWidget(_buildTestApp(db: db, router: router));
      await _settle(tester);

      final listFinder = find.byType(ListView).first;
      await tester.drag(listFinder, const Offset(0, -300));
      await _settle(tester);
      final offsetBefore = tester
          .state<ScrollableState>(
            find.descendant(of: listFinder, matching: find.byType(Scrollable)),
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
      await _settle(tester);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Today'),
        ),
      );
      await _settle(tester);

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

      await _disposeApp(tester, router, db);
    });

    testWidgets(
      'More screen opens all 4 secondary screens and navigates back',
      (tester) async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        final router = AppRouter.createRouter(
          initialLocation: AppRoutes.morePath,
        );
        await tester.pumpWidget(_buildTestApp(db: db, router: router));
        await _settle(tester);

        final entries = [
          ('Notes', 'No notes yet'),
          ('Idea Vault', 'No ideas yet'),
          ('MoodSpace', 'How are you feeling?'),
          ('Settings', 'Minimum Attendance Threshold'),
        ];

        for (final (title, heading) in entries) {
          await tester.ensureVisible(find.text(title));
          await tester.tap(find.text(title));
          await _settle(tester);

          expect(find.text(heading), findsOneWidget);

          await tester.tap(find.byTooltip('Back'));
          await tester.pumpAndSettle();

          expect(find.text('Explore Dude'), findsOneWidget);
        }

        await _disposeApp(tester, router, db);
      },
    );

    testWidgets('Today View all links navigate to matching destinations', (
      tester,
    ) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final router = AppRouter.createRouter();
      await tester.pumpWidget(_buildTestApp(db: db, router: router));
      await _settle(tester);

      Future<void> tapViewAllForSection(String sectionTitle) async {
        final header = find.text(sectionTitle);
        final todayScrollable = find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          header,
          250,
          scrollable: todayScrollable,
        );
        await tester.ensureVisible(header);
        await _settle(tester);

        final headerRow = find.ancestor(of: header, matching: find.byType(Row));
        final viewAll = find.descendant(
          of: headerRow,
          matching: find.text('View all'),
        );
        await tester.ensureVisible(viewAll);
        await tester.tap(viewAll);
        await _settle(tester);
      }

      // Schedule
      await tapViewAllForSection("Today's Schedule");
      expect(find.text('Weekly Timetable'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Today'),
        ),
      );
      await _settle(tester);

      // Attendance
      await tapViewAllForSection('Attendance Overview');
      expect(find.text('Overall Attendance'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Today'),
        ),
      );
      await _settle(tester);

      // Tasks
      await tapViewAllForSection('Upcoming Tasks');
      expect(find.text('No pending tasks'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Today'),
        ),
      );
      await _settle(tester);

      // Notes (pushed above shell)
      await tapViewAllForSection('Quick Notes');
      expect(find.byType(NotesScreen), findsOneWidget);

      await _disposeApp(tester, router, db);
    });

    testWidgets('deep-linked secondary route falls back cleanly to Today', (
      tester,
    ) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final router = AppRouter.createRouter(
        initialLocation: AppRoutes.notesPath,
      );
      await tester.pumpWidget(_buildTestApp(db: db, router: router));
      await _settle(tester);

      expect(find.text('No notes yet'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await _settle(tester);

      expect(find.text("Today's Schedule"), findsOneWidget);

      await _disposeApp(tester, router, db);
    });

    testWidgets(
      'renders cleanly across phone and tablet sizes with no overflow',
      (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.view.devicePixelRatio = 1.0;

        for (final size in const [
          Size(320, 640),
          Size(390, 844),
          Size(800, 1280),
        ]) {
          tester.view.physicalSize = size;
          final db = AppDatabase.forTesting(NativeDatabase.memory());
          final router = AppRouter.createRouter();
          await tester.pumpWidget(
            _buildTestApp(key: ValueKey(size), db: db, router: router),
          );
          await _settle(tester);
          expect(tester.takeException(), isNull, reason: 'Today at $size');

          await tester.tap(
            find.descendant(
              of: find.byType(NavigationBar),
              matching: find.text('More'),
            ),
          );
          await _settle(tester);
          expect(tester.takeException(), isNull, reason: 'More at $size');

          await _disposeApp(tester, router, db);
        }
      },
    );
  });
}
