import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../database/database_constants.dart';
import '../theme/app_accents.dart';
import '../theme/app_spacing.dart';
import '../utils/friendly_dates.dart';
import 'dude_card.dart';

/// Compact coloured label.
class DudeTag extends StatelessWidget {
  const DudeTag({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
  });

  /// Soft tag tinted with [accent].
  DudeTag.soft(
    BuildContext context, {
    super.key,
    required this.label,
    required DudeAccent accent,
    this.icon,
  }) : background = accent.soft(context),
       foreground = accent.onSurface(context);

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 13, color: foreground),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: foreground,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Fades and lifts its child in once, staggered by [index].
class DudeEntrance extends StatefulWidget {
  const DudeEntrance({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  State<DudeEntrance> createState() => _DudeEntranceState();
}

class _DudeEntranceState extends State<DudeEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curve;

  @override
  void initState() {
    super.initState();
    final delay = 55 * widget.index.clamp(0, 7);
    final total = 380 + delay;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: total),
    )..forward();
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _curve,
    child: widget.child,
    builder: (context, child) => Opacity(
      opacity: _curve.value,
      child: Transform.translate(
        offset: Offset(0, 18 * (1 - _curve.value)),
        child: child,
      ),
    ),
  );
}

/// Thick progress ring with a notch marking the attendance target.
class DudeRing extends StatelessWidget {
  const DudeRing({
    super.key,
    required this.value,
    required this.color,
    required this.track,
    required this.child,
    this.target,
    this.size = 96,
    this.stroke = 12,
  });

  /// 0–1.
  final double value;
  final double? target;
  final Color color;
  final Color track;
  final double size;
  final double stroke;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
    duration: const Duration(milliseconds: 800),
    curve: Curves.easeOutCubic,
    builder: (context, v, child) => CustomPaint(
      painter: _RingPainter(v, target, color, track, stroke),
      child: SizedBox.square(dimension: size, child: child),
    ),
    child: Padding(
      padding: EdgeInsets.all(stroke + 5),
      child: Center(
        child: FittedBox(fit: BoxFit.scaleDown, child: child),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter(
    this.value,
    this.target,
    this.color,
    this.track,
    this.stroke,
  );

  final double value;
  final double? target;
  final Color color;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
    if (value > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * value,
        false,
        paint..color = color,
      );
    }
    if (target != null && target! > 0 && target! < 1) {
      final a = -math.pi / 2 + math.pi * 2 * target!;
      final dir = Offset(math.cos(a), math.sin(a));
      final r = rect.width / 2;
      canvas.drawCircle(
        rect.center + dir * r,
        stroke * 0.24,
        Paint()..color = value >= target! ? track.withValues(alpha: 1) : color,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value ||
      old.target != target ||
      old.color != color ||
      old.track != track;
}

/// Previous / pick / next date control.
class DudeDateSwitcher extends StatelessWidget {
  const DudeDateSwitcher({
    super.key,
    required this.date,
    required this.caption,
    required this.onChanged,
  });

  final DateTime date;
  final String caption;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DudeCard(
      padding: const EdgeInsets.all(6),
      child: Row(
        children: [
          IconButton.filledTonal(
            tooltip: 'Previous day',
            icon: const Icon(Icons.chevron_left_rounded),
            // Calendar arithmetic keeps this correct across DST changes.
            onPressed: () =>
                onChanged(DateTime(date.year, date.month, date.day - 1)),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2035),
                );
                if (picked != null) onChanged(picked);
              },
              child: Column(
                children: [
                  Text(
                    FriendlyDates.dayWithRelative(date),
                    style: theme.textTheme.titleSmall,
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    caption,
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'Next day',
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: () =>
                onChanged(DateTime(date.year, date.month, date.day + 1)),
          ),
        ],
      ),
    );
  }
}

/// Present / Absent / Cancelled selector with meaningful colours.
///
/// Tapping the selected chip again reports [AttendanceStatus.pending] (undo).
class DudeAttendanceChips extends StatelessWidget {
  const DudeAttendanceChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  /// (value, label, accent)
  final List<(String, String, DudeAccent)> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (value, label, accent) in options)
          ChoiceChip(
            label: Text(label),
            selected: selected == value,
            visualDensity: VisualDensity.compact,
            color: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.selected)
                  ? accent.color
                  : accent.soft(context),
            ),
            labelStyle: theme.textTheme.labelLarge?.copyWith(
              fontSize: 13,
              color: selected == value ? accent.ink : accent.onSurface(context),
            ),
            onSelected: (isSelected) =>
                onSelected(isSelected ? value : AttendanceStatus.pending),
          ),
      ],
    );
  }
}
