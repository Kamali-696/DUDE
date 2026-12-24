import 'package:dude/core/theme/app_colors.dart';
import 'package:dude/core/theme/app_theme.dart';
import 'package:dude/core/widgets/dude_button.dart';
import 'package:dude/core/widgets/dude_card.dart';
import 'package:dude/core/widgets/dude_empty_state.dart';
import 'package:dude/core/widgets/dude_gradient_background.dart';
import 'package:dude/core/widgets/dude_section_header.dart';
import 'package:dude/core/widgets/dude_text_field.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrapWithTheme(
  Widget child, {
  Brightness brightness = Brightness.light,
}) {
  return MaterialApp(
    theme: brightness == Brightness.light
        ? AppTheme.lightTheme
        : AppTheme.darkTheme,
    home: Scaffold(body: child),
  );
}

void main() {
  group('DudeCard', () {
    testWidgets('renders child and handles tap', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        _wrapWithTheme(
          DudeCard(
            onTap: () => tapped = true,
            child: const Text('Card body'),
          ),
        ),
      );

      expect(find.text('Card body'), findsOneWidget);
      await tester.tap(find.text('Card body'));
      expect(tapped, isTrue);
    });

    testWidgets('applies custom backgroundColor when no gradient is set', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithTheme(
          const DudeCard(
            backgroundColor: AppColors.lightMint,
            child: Text('Mint'),
          ),
        ),
      );

      final box = tester.widget<DecoratedBox>(find.byType(DecoratedBox).first);
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, AppColors.lightMint);
      expect(decoration.gradient, isNull);
    });

    testWidgets('applies gradient when provided', (tester) async {
      await tester.pumpWidget(
        _wrapWithTheme(
          const DudeCard(
            gradient: AppColors.lightCardGradient,
            child: Text('Gradient'),
          ),
        ),
      );

      final box = tester.widget<DecoratedBox>(find.byType(DecoratedBox).first);
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.gradient, AppColors.lightCardGradient);
      expect(decoration.color, isNull);
    });
  });

  group('DudeButton', () {
    testWidgets('primary button triggers onPressed', (tester) async {
      var pressed = false;
      await tester.pumpWidget(
        _wrapWithTheme(
          DudeButton(label: 'Continue', onPressed: () => pressed = true),
        ),
      );

      await tester.tap(find.text('Continue'));
      expect(pressed, isTrue);
    });

    testWidgets('secondary button triggers onPressed in dark mode', (
      tester,
    ) async {
      var pressed = false;
      await tester.pumpWidget(
        _wrapWithTheme(
          DudeButton(
            label: 'Cancel',
            variant: DudeButtonVariant.secondary,
            onPressed: () => pressed = true,
          ),
          brightness: Brightness.dark,
        ),
      );

      await tester.tap(find.text('Cancel'));
      expect(pressed, isTrue);
    });

    testWidgets('disabled primary and secondary buttons ignore taps', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithTheme(
          const Column(
            children: [
              DudeButton(label: 'Off Primary', onPressed: null),
              DudeButton(
                label: 'Off Secondary',
                variant: DudeButtonVariant.secondary,
                onPressed: null,
              ),
            ],
          ),
        ),
      );

      final elevated = tester.widget<ElevatedButton>(
        find.byType(ElevatedButton),
      );
      final outlined = tester.widget<OutlinedButton>(
        find.byType(OutlinedButton),
      );
      expect(elevated.onPressed, isNull);
      expect(outlined.onPressed, isNull);
    });
  });

  group('DudeTextField', () {
    testWidgets('renders label, hint, and updates text', (tester) async {
      String? latestValue;
      await tester.pumpWidget(
        _wrapWithTheme(
          DudeTextField(
            label: 'Name',
            hint: 'Enter your name',
            onChanged: (value) => latestValue = value,
          ),
        ),
      );

      expect(find.text('Name'), findsOneWidget);
      expect(find.text('Enter your name'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'Alex');
      expect(latestValue, 'Alex');
    });
  });

  group('DudeSectionHeader', () {
    testWidgets('shows title and optional action callback', (tester) async {
      var acted = false;
      await tester.pumpWidget(
        _wrapWithTheme(
          DudeSectionHeader(
            title: 'Palette',
            actionText: 'See all',
            onAction: () => acted = true,
          ),
        ),
      );

      expect(find.text('Palette'), findsOneWidget);
      await tester.tap(find.text('See all'));
      expect(acted, isTrue);
    });

    testWidgets('omits action button when actionText is null', (tester) async {
      await tester.pumpWidget(
        _wrapWithTheme(const DudeSectionHeader(title: 'Typography')),
      );

      expect(find.text('Typography'), findsOneWidget);
      expect(find.byType(TextButton), findsNothing);
    });
  });

  group('DudeEmptyState', () {
    testWidgets('renders icon, title, description, and optional action', (
      tester,
    ) async {
      var acted = false;
      await tester.pumpWidget(
        _wrapWithTheme(
          DudeEmptyState(
            icon: Icons.wb_sunny_outlined,
            title: 'Nothing yet',
            description: 'Everything looks calm.',
            action: DudeButton(
              label: 'Retry',
              onPressed: () => acted = true,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.wb_sunny_outlined), findsOneWidget);
      expect(find.text('Nothing yet'), findsOneWidget);
      expect(find.text('Everything looks calm.'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      expect(acted, isTrue);
    });
  });

  group('DudeGradientBackground', () {
    testWidgets('uses light and dark theme gradients automatically', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithTheme(const DudeGradientBackground(child: SizedBox())),
      );
      var box = tester.widget<DecoratedBox>(find.byType(DecoratedBox).first);
      expect(
        (box.decoration as BoxDecoration).gradient,
        AppColors.lightBackgroundGradient,
      );

      await tester.pumpWidget(
        _wrapWithTheme(
          const DudeGradientBackground(child: SizedBox()),
          brightness: Brightness.dark,
        ),
      );
      await tester.pumpAndSettle();
      box = tester.widget<DecoratedBox>(find.byType(DecoratedBox).first);
      expect(
        (box.decoration as BoxDecoration).gradient,
        AppColors.darkBackgroundGradient,
      );
    });
  });
}
