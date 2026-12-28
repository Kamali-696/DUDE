import 'package:dude/core/theme/app_accents.dart';
import 'package:dude/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05;
  final y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

void main() {
  const accents = [
    DudeAccents.sun,
    DudeAccents.blue,
    DudeAccents.green,
    DudeAccents.coral,
    DudeAccents.pink,
    DudeAccents.violet,
    DudeAccents.slate,
  ];

  testWidgets('light blocks are pastel gradients with readable text', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );
    for (final accent in accents) {
      final block = accent.block(context);
      for (final fill in [block.color, block.end]) {
        expect(fill.computeLuminance(), greaterThan(0.55));
        // WCAG AAA for body text.
        expect(_contrast(block.ink, fill), greaterThan(7));
      }
      expect(block.color, isNot(block.end));
    }
  });
}
