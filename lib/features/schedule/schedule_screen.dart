import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/dude_button.dart';
import '../../core/widgets/dude_card.dart';
import '../../core/widgets/dude_empty_state.dart';
import '../../core/widgets/dude_gradient_background.dart';
import '../../core/widgets/dude_section_header.dart';
import 'data/schedule_repository.dart';
import 'providers/schedule_providers.dart';
import 'widgets/exception_form_dialog.dart';
import 'widgets/period_form_dialog.dart';

/// Schedule & Timetable Management screen (Phase 4).
///
/// Displays the recurring weekly timetable grouped by weekday and ordered by
/// start time, plus one-off date exceptions and quick access to Subjects.
class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({super.key, required this.onOpenSubjects});

  final VoidCallback onOpenSubjects;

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

    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);
    final activeSubjects = activeSubjectsAsync.asData?.value ?? const [];
    final allSubjects = allSubjectsAsync.asData?.value ?? const [];
    final subjectMap = {for (final s in allSubjects) s.id: s};
    final dayEntries = dayEntriesAsync.asData?.value ?? const [];

    return DudeGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Schedule'),
          actions: [
            TextButton.icon(
              onPressed: onOpenSubjects,
              icon: const Icon(Icons.menu_book_outlined, size: 18),
              label: const Text('Subjects'),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              // Weekday switcher
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final (dayNum, label) in _weekdayChips) ...[
                      ChoiceChip(
                        label: Text(label),
                        selected: selectedDay == dayNum,
                        onSelected: (_) => ref
                            .read(selectedWeekdayProvider.notifier)
                            .select(dayNum),
                      ),
                      if (dayNum < 7) const SizedBox(width: AppSpacing.xs),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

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
                        badgeColor: theme.brightness == Brightness.light
                            ? dudeColors.skyBlue
                            : dudeColors.skyBlue.withValues(alpha: 0.2),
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
                        _PeriodCard(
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
                        if (i < entries.length - 1)
                          const SizedBox(height: AppSpacing.xs),
                      ],
                    ],
                  );
                },
              ),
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
              DudeCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Previous day',
                      icon: const Icon(Icons.chevron_left_rounded),
                      onPressed: () => ref
                          .read(selectedExceptionDateProvider.notifier)
                          .select(
                            selectedDate.subtract(const Duration(days: 1)),
                          ),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            ref
                                .read(selectedExceptionDateProvider.notifier)
                                .select(picked);
                          }
                        },
                        child: Column(
                          children: [
                            Text(
                              ScheduleRepository.toIsoDate(selectedDate),
                              style: theme.textTheme.titleSmall,
                            ),
                            Text(
                              'Overrides only this date',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next day',
                      icon: const Icon(Icons.chevron_right_rounded),
                      onPressed: () => ref
                          .read(selectedExceptionDateProvider.notifier)
                          .select(selectedDate.add(const Duration(days: 1))),
                    ),
                  ],
                ),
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
                        'classes on ${ScheduleRepository.toIsoDate(selectedDate)}.',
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
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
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
    final dudeColors = DudeColors.of(context);
    final barColor = entry.isLab ? dudeColors.mint : dudeColors.lavender;
    final tagColor = theme.brightness == Brightness.light
        ? barColor
        : barColor.withValues(alpha: 0.2);

    return DudeCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 44,
            decoration: BoxDecoration(
              color: barColor,
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subject?.name ?? 'Subject #${entry.subjectId}',
                  style: theme.textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xxs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${ScheduleRepository.formatMinutes(entry.startTimeMinutes)} '
                      '– ${ScheduleRepository.formatMinutes(entry.endTimeMinutes)}',
                      style: theme.textTheme.bodySmall,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: tagColor,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusSm,
                        ),
                      ),
                      child: Text(
                        entry.isLab ? 'Lab · 1 unit' : 'Theory',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit period',
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: onEdit,
          ),
          IconButton(
            tooltip: 'Delete period',
            icon: const Icon(Icons.delete_outline_rounded, size: 20),
            onPressed: onDelete,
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
    final dudeColors = DudeColors.of(context);

    final (label, tint) = switch (exception.exceptionType) {
      TimetableExceptionType.extra => ('Extra', dudeColors.mint),
      TimetableExceptionType.substitute => ('Substitute', dudeColors.skyBlue),
      TimetableExceptionType.rescheduled => ('Rescheduled', dudeColors.peach),
      TimetableExceptionType.cancelled => ('Cancelled', dudeColors.lavender),
      _ => (exception.exceptionType, dudeColors.lavender),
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
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.xxs,
            ),
            decoration: BoxDecoration(
              color: theme.brightness == Brightness.light
                  ? tint
                  : tint.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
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
