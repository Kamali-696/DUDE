import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_constants.dart';
import '../../core/theme/app_accents.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/friendly_dates.dart';
import '../../core/widgets/dude_bits.dart';
import '../../core/widgets/dude_button.dart';
import '../../core/widgets/dude_card.dart';
import '../../core/widgets/dude_empty_state.dart';
import '../../core/widgets/dude_feature_header.dart';
import '../../core/widgets/dude_gradient_background.dart';
import '../../core/widgets/dude_section_header.dart';
import '../attendance/providers/attendance_providers.dart';
import 'data/schedule_repository.dart';
import 'providers/schedule_providers.dart';
import 'widgets/exception_form_dialog.dart';
import 'widgets/holidays_section.dart';
import 'widgets/period_form_dialog.dart';

/// Schedule & Timetable Management screen (Phase 4).
///
/// Displays the recurring weekly timetable grouped by weekday and ordered by
/// start time, plus one-off date exceptions and quick access to Subjects.
class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({
    super.key,
    required this.onOpenSubjects,
    this.onOpenAttendance,
  });

  final VoidCallback onOpenSubjects;
  final VoidCallback? onOpenAttendance;

  /// Opens Attendance on the latest date (today included) for [weekday].
  void _markAttendance(WidgetRef ref, int weekday) {
    final now = DateTime.now();
    final daysBack = (now.weekday - weekday) % 7;
    ref
        .read(selectedAttendanceDateProvider.notifier)
        .select(DateTime(now.year, now.month, now.day - daysBack));
    onOpenAttendance!();
  }

  static const List<(int, String)> _weekdayChips = [
    (1, 'Mon'),
    (2, 'Tue'),
    (3, 'Wed'),
    (4, 'Thu'),
    (5, 'Fri'),
    (6, 'Sat'),
    (7, 'Sun'),
  ];

  Future<void> _openPeriodDialog(
    BuildContext context, {
    required int selectedDay,
    required List<Subject> activeSubjects,
    TimetableEntry? existing,
  }) async {
    if (activeSubjects.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Add at least one subject before adding periods.'),
          ),
        );
      onOpenSubjects();
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (context) => PeriodFormDialog(
        initialDayOfWeek: selectedDay,
        subjects: activeSubjects,
        existing: existing,
      ),
    );
  }

  Future<void> _openExceptionDialog(
    BuildContext context, {
    required DateTime selectedDate,
    required List<Subject> activeSubjects,
    required List<TimetableEntry> dayEntries,
    TimetableException? existing,
  }) async {
    if (activeSubjects.isEmpty && existing == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Add a subject first to record class exceptions.'),
          ),
        );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (context) => ExceptionFormDialog(
        initialDate: selectedDate,
        subjects: activeSubjects,
        dayEntries: dayEntries,
        existing: existing,
      ),
    );
  }

  Future<void> _deletePeriod(
    BuildContext context,
    WidgetRef ref,
    TimetableEntry entry,
  ) async {
    final outcome = await ref
        .read(scheduleRepositoryProvider)
        .deleteTimetableEntry(entry.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            outcome == DeletePeriodOutcome.deleted
                ? 'Period removed'
                : 'Period deactivated (past history preserved)',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDay = ref.watch(selectedWeekdayProvider);
    final selectedDate = ref.watch(selectedExceptionDateProvider);
    final activeSubjectsAsync = ref.watch(activeSubjectsProvider);
    final allSubjectsAsync = ref.watch(allSubjectsProvider);
    final dayEntriesAsync = ref.watch(dayTimetableProvider);
    final exceptionsAsync = ref.watch(dateExceptionsProvider);
    final isDayOff =
        ref
            .watch(holidaysProvider)
            .asData
            ?.value
            .weekdays
            .contains(selectedDay) ??
        false;

    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);
    final activeSubjects = activeSubjectsAsync.asData?.value ?? const [];
    final allSubjects = allSubjectsAsync.asData?.value ?? const [];
    final subjectMap = {for (final s in allSubjects) s.id: s};
    final dayEntries = dayEntriesAsync.asData?.value ?? const [];

    return DudeGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            DudeFeatureHeader(
              title: 'Schedule',
              accent: DudeAccents.blue,
              motif: DudeMotif.blocks,
              trailing: TextButton.icon(
                onPressed: onOpenSubjects,
                style: TextButton.styleFrom(
                  foregroundColor: DudeAccents.blue.strong,
                  backgroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                icon: const Icon(Icons.menu_book_rounded, size: 18),
                label: const Text('Subjects'),
              ),
              child: Row(
                children: [
                  for (final (dayNum, label) in _weekdayChips)
                    Expanded(
                      child: _DayCell(
                        label: label,
                        isToday: DateTime.now().weekday == dayNum,
                        selected: selectedDay == dayNum,
                        onTap: () => ref
                            .read(selectedWeekdayProvider.notifier)
                            .select(dayNum),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Separate list children, so off-screen sections build lazily.
            for (final section in <Widget>[
              // Recurring Weekly Timetable Section
              DudeSectionHeader(
                title: 'Weekly Timetable',
                actionText: 'Add period',
                onAction: () => _openPeriodDialog(
                  context,
                  selectedDay: selectedDay,
                  activeSubjects: activeSubjects,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              if (isDayOff)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: DudeCard(
                    child: Text(
                      dayEntries.isEmpty
                          ? 'Holiday, no classes. This is one of your weekly '
                                'days off.'
                          : 'Holiday, no classes. The periods below are saved '
                                'but hidden while this is a day off.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ),
              dayEntriesAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => DudeCard(
                  padding: EdgeInsets.zero,
                  child: DudeEmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Could not load timetable',
                    description: error.toString(),
                  ),
                ),
                data: (entries) {
                  if (entries.isEmpty) {
                    return DudeCard(
                      padding: EdgeInsets.zero,
                      child: DudeEmptyState(
                        icon: Icons.calendar_today_rounded,
                        badgeColor: DudeAccents.blue.soft(context),
                        title: activeSubjects.isEmpty
                            ? 'Start by adding subjects'
                            : 'No periods scheduled',
                        description: activeSubjects.isEmpty
                            ? 'Create your subjects first, then build your '
                                  'weekly class schedule.'
                            : 'Add recurring theory or lab periods for this '
                                  'weekday.',
                        action: DudeButton(
                          label: activeSubjects.isEmpty
                              ? 'Manage Subjects'
                              : 'Add Period',
                          icon: Icons.add_rounded,
                          onPressed: activeSubjects.isEmpty
                              ? onOpenSubjects
                              : () => _openPeriodDialog(
                                  context,
                                  selectedDay: selectedDay,
                                  activeSubjects: activeSubjects,
                                ),
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: [
                      for (var i = 0; i < entries.length; i++) ...[
                        DudeEntrance(
                          key: ValueKey(entries[i].id),
                          index: i,
                          child: _PeriodCard(
                            entry: entries[i],
                            subject: subjectMap[entries[i].subjectId],
                            onEdit: () => _openPeriodDialog(
                              context,
                              selectedDay: selectedDay,
                              activeSubjects: activeSubjects,
                              existing: entries[i],
                            ),
                            onDelete: () =>
                                _deletePeriod(context, ref, entries[i]),
                          ),
                        ),
                        if (i < entries.length - 1)
                          _GapRow(
                            minutes:
                                entries[i + 1].startTimeMinutes -
                                entries[i].endTimeMinutes,
                          ),
                      ],
                      if (onOpenAttendance != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        DudeButton(
                          label: 'Mark attendance',
                          icon: Icons.fact_check_rounded,
                          isFullWidth: true,
                          onPressed: () => _markAttendance(ref, selectedDay),
                        ),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),

              const HolidaysSection(),
              const SizedBox(height: AppSpacing.lg),

              // One-Off Date Exceptions Section
              DudeSectionHeader(
                title: 'One-Off Exceptions',
                actionText: 'Add exception',
                onAction: () => _openExceptionDialog(
                  context,
                  selectedDate: selectedDate,
                  activeSubjects: activeSubjects,
                  dayEntries: dayEntries,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              DudeDateSwitcher(
                date: selectedDate,
                caption: 'Changes only this date',
                onChanged: ref
                    .read(selectedExceptionDateProvider.notifier)
                    .select,
              ),
              const SizedBox(height: AppSpacing.sm),
              exceptionsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => Text(
                  error.toString(),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
                data: (exceptions) {
                  if (exceptions.isEmpty) {
                    return DudeCard(
                      child: Text(
                        'No extra, substitute, rescheduled, or cancelled '
                        'classes on ${FriendlyDates.short(selectedDate)}.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: dudeColors.secondaryText,
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: [
                      for (var i = 0; i < exceptions.length; i++) ...[
                        _ExceptionCard(
                          exception: exceptions[i],
                          subject: exceptions[i].subjectId == null
                              ? null
                              : subjectMap[exceptions[i].subjectId!],
                          onEdit: () => _openExceptionDialog(
                            context,
                            selectedDate: selectedDate,
                            activeSubjects: activeSubjects,
                            dayEntries: dayEntries,
                            existing: exceptions[i],
                          ),
                          onDelete: () async {
                            final ok = await ref
                                .read(scheduleRepositoryProvider)
                                .deleteException(exceptions[i].id);
                            if (!context.mounted) return;
                            if (!ok) {
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Cannot delete exception linked to '
                                      'attendance history.',
                                    ),
                                  ),
                                );
                            }
                          },
                        ),
                        if (i < exceptions.length - 1)
                          const SizedBox(height: AppSpacing.xs),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.md),
            ])
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: section,
              ),
          ],
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.label,
    required this.isToday,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool isToday;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final block = DudeAccents.blue.block(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = selected ? DudeAccents.blue.strong : block.ink;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          height: 58,
          decoration: BoxDecoration(
            color: selected
                ? Colors.white
                : Colors.white.withValues(alpha: isDark ? 0.13 : 0.4),
            borderRadius: BorderRadius.circular(18),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: color,
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isToday
                        ? (selected || !isDark
                              ? DudeAccents.coral.color
                              : DudeAccents.sun.color)
                        : Colors.transparent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Breathing room between two periods, labelled when it is a real break.
class _GapRow extends StatelessWidget {
  const _GapRow({required this.minutes});

  final int minutes;

  @override
  Widget build(BuildContext context) {
    if (minutes < 15) return const SizedBox(height: 6);
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    final label = [
      if (hours > 0) '$hours h',
      if (rest > 0) '$rest min',
    ].join(' ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(72, 8, 0, 8),
      child: Row(
        children: [
          Icon(
            Icons.local_cafe_rounded,
            size: 15,
            color: DudeColors.of(context).secondaryText,
          ),
          const SizedBox(width: 6),
          Text('$label free', style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _PeriodCard extends StatelessWidget {
  const _PeriodCard({
    required this.entry,
    required this.subject,
    required this.onEdit,
    required this.onDelete,
  });

  final TimetableEntry entry;
  final Subject? subject;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = DudeAccents.forId(entry.subjectId);
    final block = accent.block(context);
    final ink = block.ink;
    final start = ScheduleRepository.formatMinutes(entry.startTimeMinutes)
        .split(' ');
    // Longer classes are visibly taller.
    final minutes = entry.endTimeMinutes - entry.startTimeMinutes;
    final minHeight = (minutes * 1.35).clamp(82.0, 170.0);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 60,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.topLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(start.first, style: theme.textTheme.titleLarge),
                    Text(start.last, style: theme.textTheme.labelMedium),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: DudeCard(
              onTap: onEdit,
              gradient: block.gradient,
              padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: minHeight - 24),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            subject?.name ?? 'Subject #${entry.subjectId}',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: ink,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Until ${ScheduleRepository.formatMinutes(entry.endTimeMinutes)}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: ink,
                                ),
                              ),
                              DudeTag(
                                label: entry.isLab ? 'Lab · 1 unit' : 'Theory',
                                background: ink.withValues(alpha: 0.15),
                                foreground: ink,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Edit period',
                      icon: Icon(Icons.edit_rounded, size: 19, color: ink),
                      visualDensity: VisualDensity.compact,
                      onPressed: onEdit,
                    ),
                    IconButton(
                      tooltip: 'Delete period',
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: ink,
                      ),
                      visualDensity: VisualDensity.compact,
                      onPressed: onDelete,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExceptionCard extends StatelessWidget {
  const _ExceptionCard({
    required this.exception,
    required this.subject,
    required this.onEdit,
    required this.onDelete,
  });

  final TimetableException exception;
  final Subject? subject;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final (label, tint) = switch (exception.exceptionType) {
      TimetableExceptionType.extra => ('Extra', DudeAccents.green),
      TimetableExceptionType.substitute => ('Substitute', DudeAccents.sun),
      TimetableExceptionType.rescheduled => ('Rescheduled', DudeAccents.violet),
      TimetableExceptionType.cancelled => ('Cancelled', DudeAccents.coral),
      _ => (exception.exceptionType, DudeAccents.slate),
    };

    final timeText =
        exception.startTimeMinutes != null && exception.endTimeMinutes != null
        ? '${ScheduleRepository.formatMinutes(exception.startTimeMinutes!)} '
              '– ${ScheduleRepository.formatMinutes(exception.endTimeMinutes!)}'
        : null;

    return DudeCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          DudeTag.soft(context, label: label, accent: tint),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subject?.name ??
                      (exception.timetableEntryId != null
                          ? 'Period #${exception.timetableEntryId}'
                          : 'Class Override'),
                  style: theme.textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (timeText != null || exception.reason != null)
                  Text(
                    [
                      ?timeText,
                      if (exception.reason != null &&
                          exception.reason!.isNotEmpty)
                        exception.reason!,
                    ].join(' · '),
                    style: theme.textTheme.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit exception',
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: onEdit,
          ),
          IconButton(
            tooltip: 'Remove exception',
            icon: const Icon(Icons.delete_outline_rounded, size: 20),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
