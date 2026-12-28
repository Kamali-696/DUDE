import 'package:drift/native.dart';
import 'package:dude/app/app.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_provider.dart';
import 'package:dude/core/theme/app_theme.dart';
import 'package:dude/core/widgets/dude_intro.dart';
import 'package:dude/features/notifications/providers/notification_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/noop_notification_client.dart';

void main() {
  testWidgets('centres ;DUDE and waits until the app is ready', (tester) async {
    var done = 0;
    Widget intro({required bool ready}) => MaterialApp(
      theme: AppTheme.lightTheme,
      home: DudeIntro(ready: ready, onDone: () => done++),
    );
    await tester.pumpWidget(intro(ready: false));
    await tester.pump(const Duration(milliseconds: 900));

    final word = tester.getRect(
      find.ancestor(of: find.text(';'), matching: find.byType(Row)),
    );
    final screen = tester.getRect(find.byType(DudeIntro));
    expect(word.center.dx, moreOrLessEquals(screen.center.dx));
    expect(word.center.dy, moreOrLessEquals(screen.center.dy));

    // Keeps waving while loading.
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(done, 0);

    await tester.pumpWidget(intro(ready: true));
    await tester.pumpAndSettle();
    expect(done, 1);
  });

  testWidgets('hands over to the app', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          localNotificationClientProvider.overrideWithValue(
            NoopNotificationClient(),
          ),
        ],
        child: const DudeApp(showIntro: true),
      ),
    );
    await tester.pump();
    expect(find.byType(DudeIntro), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(DudeIntro), findsNothing);
    expect(find.text("Today's Schedule"), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('finishes with animations turned off', (tester) async {
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: DudeIntro(ready: true, onDone: () => done++),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(done, 1);
  });
}
