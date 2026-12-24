import 'package:dude/app/app.dart';
import 'package:dude/core/theme/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('DudeApp configures light, dark, and system themes', (
    tester,
  ) async {
    await tester.pumpWidget(const DudeApp());

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.themeMode, ThemeMode.system);
    expect(materialApp.theme?.brightness, Brightness.light);
    expect(materialApp.darkTheme?.brightness, Brightness.dark);
    expect(
      materialApp.theme?.extension<DudeColors>()?.lavender,
      AppColors.lightLavender,
    );
    expect(
      materialApp.darkTheme?.extension<DudeColors>()?.lavender,
      AppColors.darkLavender,
    );
  });

  testWidgets('DudeApp renders the temporary design preview screen', (
    tester,
  ) async {
    await tester.pumpWidget(const DudeApp());

    expect(find.text('Dude Design Preview'), findsOneWidget);
    expect(find.text('Pastel Colors'), findsOneWidget);
  });

  testWidgets('Design preview toggles between System, Light, and Dark modes', (
    tester,
  ) async {
    await tester.pumpWidget(const DudeApp());

    expect(find.text('System'), findsOneWidget);

    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();
    expect(find.text('Light'), findsOneWidget);

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(find.text('Dark'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(find.text('System'), findsOneWidget);
  });
}
