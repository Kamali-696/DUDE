import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_accents.dart';
import '../theme/app_spacing.dart';

/// Abstract pattern painted behind a feature header.
enum DudeMotif { blocks, rings, waves, burst, petals, dots }

/// Full-bleed, colour-blocked header that gives each feature its own identity.
///
/// Extends behind the status bar and picks matching status-bar icons.
class DudeFeatureHeader extends StatelessWidget {
  const DudeFeatureHeader({
    super.key,
    required this.title,
    required this.accent,
    required this.motif,
    this.subtitle,
    this.onBack,
    this.trailing,
    this.child,
  });

  final String title;
  final String? subtitle;
  final DudeAccent accent;
  final DudeMotif motif;
  final VoidCallback? onBack;
  final Widget? trailing;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final block = accent.block(context);
    final ink = block.ink;
    final isPastel = theme.brightness == Brightness.light;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusBarStyleFor(ink),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: block.gradient),
          child: CustomPaint(
            painter: _MotifPainter(motif, ink, isPastel),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        if (onBack != null) ...[
                          DudeRoundIconButton(
                            icon: Icons.arrow_back_rounded,
                            tooltip: 'Back',
                            ink: ink,
                            onPressed: onBack!,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                        ],
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                title,
                                maxLines: 1,
                                style: theme.textTheme.displayLarge?.copyWith(
                                  color: ink,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (trailing != null) ...[
                          const SizedBox(width: AppSpacing.xs),
                          trailing!,
                        ],
                      ],
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: ink.withValues(alpha: 0.86),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (child != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      DudeOnAccent(accent: accent, child: child!),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Status-bar style that stays readable on a surface whose text is [ink].
SystemUiOverlayStyle statusBarStyleFor(Color ink) {
  final lightIcons = ink.computeLuminance() > 0.5;
  return (lightIcons ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
      .copyWith(statusBarColor: Colors.transparent);
}

/// Re-themes chips placed on top of an accent block.
class DudeOnAccent extends StatelessWidget {
  const DudeOnAccent({super.key, required this.accent, required this.child});

  final DudeAccent accent;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final block = accent.block(context);
    final ink = block.ink;
    return Theme(
      data: theme.copyWith(
        chipTheme: theme.chipTheme.copyWith(
          color: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? ink
                // Opaque blend: chips paint translucent fills over white.
                : Color.alphaBlend(
                    theme.brightness == Brightness.light
                        ? Colors.white.withValues(alpha: 0.6)
                        : ink.withValues(alpha: 0.14),
                    block.color,
                  ),
          ),
          labelStyle: theme.textTheme.labelLarge?.copyWith(
            fontSize: 13.5,
            color: WidgetStateColor.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? (ink.computeLuminance() > 0.5 ? accent.strong : block.color)
                  : ink,
            ),
          ),
        ),
      ),
      child: child,
    );
  }
}

class DudeRoundIconButton extends StatelessWidget {
  const DudeRoundIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.ink,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final Color ink;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: ink.withValues(alpha: 0.14),
      foregroundColor: ink,
    ),
    icon: Icon(icon),
  );
}

class _MotifPainter extends CustomPainter {
  const _MotifPainter(this.motif, this.ink, this.isPastel);

  final DudeMotif motif;
  final Color ink;
  final bool isPastel;

  @override
  void paint(Canvas canvas, Size size) {
    final light = Paint()
      ..color = Colors.white.withValues(alpha: isPastel ? 0.34 : 0.13);
    final shade = Paint()
      ..color = isPastel
          ? ink.withValues(alpha: 0.05)
          : Colors.black.withValues(alpha: 0.07);
    final w = size.width;
    final h = size.height;

    switch (motif) {
      case DudeMotif.blocks:
        const s = 44.0;
        const cells = [(0, 0), (1, 1), (2, 0), (3, 1), (0, 2), (2, 2), (1, 3)];
        for (final (cx, cy) in cells) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(w - (cx + 1) * s + 6, cy * s - 10, s - 6, s - 6),
              const Radius.circular(12),
            ),
            cx.isEven ? light : shade,
          );
        }
      case DudeMotif.rings:
        final ring = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 16
          ..color = Colors.white.withValues(alpha: isPastel ? 0.36 : 0.16);
        for (var r = 34.0; r < 190; r += 36) {
          canvas.drawCircle(Offset(w - 10, 16), r, ring);
        }
      case DudeMotif.waves:
        for (var i = 0; i < 3; i++) {
          final y = h * (0.34 + i * 0.24);
          final path = Path()..moveTo(0, y + 26);
          path.cubicTo(w * .28, y - 30, w * .52, y + 52, w * .74, y);
          path.cubicTo(w * .86, y - 26, w * .94, y - 22, w, y - 30);
          path
            ..lineTo(w, h)
            ..lineTo(0, h)
            ..close();
          canvas.drawPath(path, i.isEven ? light : shade);
        }
      case DudeMotif.burst:
        final c = Offset(w - 36, 30);
        const rays = 16;
        for (var i = 0; i < rays; i += 2) {
          final a = i * 2 * math.pi / rays;
          const spread = math.pi / rays;
          canvas.drawPath(
            Path()
              ..moveTo(c.dx, c.dy)
              ..lineTo(
                c.dx + math.cos(a - spread) * 420,
                c.dy + math.sin(a - spread) * 420,
              )
              ..lineTo(
                c.dx + math.cos(a + spread) * 420,
                c.dy + math.sin(a + spread) * 420,
              )
              ..close(),
            light,
          );
        }
      case DudeMotif.petals:
        for (final (x, y, r) in [
          (w - 20, 10.0, 78.0),
          (w - 118, -12.0, 52.0),
          (w - 28, 118.0, 46.0),
        ]) {
          for (var i = 0; i < 6; i++) {
            canvas.save();
            canvas.translate(x, y);
            canvas.rotate(i * math.pi / 3);
            canvas.drawOval(
              Rect.fromCenter(
                center: Offset(r * 0.55, 0),
                width: r,
                height: r * 0.5,
              ),
              light,
            );
            canvas.restore();
          }
        }
      case DudeMotif.dots:
        for (var row = 0; row * 18 < h; row++) {
          for (var col = 0; col < 12; col++) {
            final r = 5.5 - col * 0.42 - row * 0.12;
            if (r <= 0.6) continue;
            canvas.drawCircle(
              Offset(w - 12 - col * 18.0, 12 + row * 18.0),
              r,
              Paint()..color = ink.withValues(alpha: 0.13),
            );
          }
        }
    }
  }

  @override
  bool shouldRepaint(_MotifPainter old) =>
      old.motif != motif || old.ink != ink || old.isPastel != isPastel;
}
