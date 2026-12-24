import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

/// Consistent header row for dividing sections on a screen.
///
/// Displays a semantic heading [title] on the left and an optional text action
/// button on the right.
class DudeSectionHeader extends StatelessWidget {
  const DudeSectionHeader({
    super.key,
    required this.title,
    this.actionText,
    this.onAction,
  });

  final String title;
  final String? actionText;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: textTheme.titleLarge),
          ),
        ),
        if (actionText != null) ...[
          const SizedBox(width: AppSpacing.xs),
          TextButton(onPressed: onAction, child: Text(actionText!)),
        ],
      ],
    );
  }
}
