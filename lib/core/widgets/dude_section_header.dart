import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

/// Section heading with an optional [actionText] link on the right.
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
    final theme = Theme.of(context);

    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: theme.textTheme.headlineMedium),
          ),
        ),
        if (actionText != null) ...[
          const SizedBox(width: AppSpacing.xs),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.onSurface,
              padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
              minimumSize: const Size(0, 40),
              shape: const StadiumBorder(),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(actionText!),
                const SizedBox(width: 2),
                const Icon(Icons.arrow_forward_rounded, size: 17),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
