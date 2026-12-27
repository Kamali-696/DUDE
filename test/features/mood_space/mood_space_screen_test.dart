import 'package:dude/core/theme/app_theme.dart';
import 'package:dude/features/mood_space/data/mood_quotes.dart';
import 'package:dude/features/mood_space/mood_space_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('displays all 7 moods, updates quote on select and refresh', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: MoodSpaceScreen(onBack: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final mood in MoodType.values) {
      expect(find.widgetWithText(ChoiceChip, mood.label), findsOneWidget);
    }

    // Select Tired mood.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Tired'));
    await tester.pumpAndSettle();

    final firstQuoteText = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .firstWhere((s) => s.startsWith('“'));
    expect(
      MoodQuotes.byMood[MoodType.tired],
      contains(firstQuoteText.substring(1, firstQuoteText.length - 1)),
    );

    // Refresh quote -> must differ immediately.
    await tester.tap(find.text('Refresh Quote'));
    await tester.pumpAndSettle();

    final secondQuoteText = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .firstWhere((s) => s.startsWith('“'));
    expect(secondQuoteText, isNot(firstQuoteText));
  });
}
