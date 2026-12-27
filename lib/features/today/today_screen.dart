import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/dude_button.dart';
import '../../core/widgets/dude_card.dart';
import '../../core/widgets/dude_gradient_background.dart';
import '../../core/widgets/dude_section_header.dart';
import '../attendance/data/attendance_repository.dart';
import '../attendance/providers/attendance_providers.dart';
import '../notes/notes_screen.dart';
import '../notes/providers/notes_providers.dart';
import '../schedule/data/schedule_repository.dart';
import '../schedule/providers/schedule_providers.dart';
import 'data/today_sample_data.dart';
import 'providers/today_providers.dart';
import 'widgets/today_greeting_header.dart';
import 'widgets/today_motivation_card.dart';

/// Main daily overview dashboard wired to live Drift/Riverpod data (Phase 10).
class TodayScreen extends ConsumerWidget {
  const TodayScreen({
    super.key,
    required this.onOpenSchedule,
    required this.onOpenAttendance,
    required this.onOpenTasks,
    required this.onOpenNotes,
    this.now,
  });

  final VoidCallback onOpenSchedule;
  final VoidCallback onOpenAttendance;
  final VoidCallback onOpenTasks;
  final VoidCallback onOpenNotes;
  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayDateProvider);
    final isoDate = ScheduleRepository.toIsoDate(today);
    final scheduleAsync = ref.watch(todayEffectiveScheduleProvider);
    final dayRecordsAsync = ref.watch(todayAttendanceRecordsProvider);
    final statsAsync = ref.watch(overallAttendanceStatsProvider);
    final tasksAsync = ref.watch(todayPriorityTasksProvider);
    final notesAsync = ref.watch(notesWithImagesProvider);
    final allSubjects = ref.watch(allSubjectsProvider).asData?.value ?? const [];
    final subjectMap = {for (final s in allSubjects) s.id: s};
    final dayRecords = dayRecordsAsync.asData?.value ?? const [];

    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);
    final isLight = theme.brightness == Brightness.light;
    Color tint(Color base) => isLight ? base : base.withValues(alpha: 0.2);

    return DudeGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              TodayGreetingHeader(now: now ?? today),
              const SizedBox(height: AppSpacing.md),
              const TodayMotivationCard(
                quote: TodaySampleData.motivationalQuote,
                caption: TodaySampleData.motivationalAuthor,
              ),
              const SizedBox(height: AppSpacing.lg),

              // Today's Effective Schedule + Quick Attendance Marking
              DudeSectionHeader(
                title: "Today's Schedule",
                actionText: 'View all',
                onAction: onOpenSchedule,
              ),
              const SizedBox(height: AppSpacing.xs),
              scheduleAsync.when(
                loading: () => const DudeCard(
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => DudeCard(
                  child: Text(
                    error.toString(),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
                data: (sessions) {
                  if (sessions.isEmpty) {
                    return DudeCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('No classes today', style: theme.textTheme.titleSmall),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            'Your schedule is clear. Add periods or extra '
                            'classes in Schedule anytime.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    );
                  }
                  return Column(
                    children: [
                      for (var i = 0; i < sessions.length; i++) ...[
                        _TodayClassCard(
                          session: sessions[i],
                          subject: subjectMap[sessions[i].subjectId],
                          currentStatus:
                              AttendanceRepository.findRecordForSession(
                                dayRecords,
                                sessions[i],
                                isoDate: isoDate,
                              )?.status ??
                              AttendanceStatus.pending,
                          onMark: (status) => ref
                              .read(attendanceRepositoryProvider)
                              .markAttendance(
                                date: today,
                                session: sessions[i],
                                status: status,
                              ),
                        ),
                        if (i < sessions.length - 1)
                          const SizedBox(height: AppSpacing.xs),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),

              // Attendance Overview
              DudeSectionHeader(
                title: 'Attendance Overview',
                actionText: 'View all',
                onAction: onOpenAttendance,
              ),
              const SizedBox(height: AppSpacing.xs),
              statsAsync.when(
                loading: () => const DudeCard(
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => DudeCard(
                  child: Text(
                    error.toString(),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
                data: (stats) {
                  final pct = stats.overall.percentage;
                  final pctText = pct == null
                      ? '—'
                      : '${pct.toStringAsFixed(1)}%';
                  return DudeCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Overall Attendance',
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                            Text(
                              pctText,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: stats.meetsThreshold == false
                                    ? theme.colorScheme.error
                                    : theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusPill,
                          ),
                          child: LinearProgressIndicator(
                            value: pct == null ? 0.0 : (pct / 100).clamp(0, 1),
                            minHeight: 8,
                            backgroundColor: dudeColors.border,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              stats.meetsThreshold == false
                                  ? dudeColors.peach
                                  : dudeColors.mint,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          pct == null
                              ? 'Mark today’s classes above to start tracking.'
                              : 'P: ${stats.overall.present} · '
                                    'A: ${stats.overall.absent} · '
                                    'C: ${stats.overall.cancelled}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),

              // Overdue & Today-due Pending Tasks (High Priority First)
              DudeSectionHeader(
                title: 'Upcoming Tasks',
                actionText: 'View all',
                onAction: onOpenTasks,
              ),
              const SizedBox(height: AppSpacing.xs),
              tasksAsync.when(
                loading: () => const DudeCard(
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => DudeCard(
                  child: Text(
                    error.toString(),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
                data: (tasks) {
                  if (tasks.isEmpty) {
                    return DudeCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'All caught up',
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            'No overdue or due-today pending tasks.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    );
                  }
                  return Column(
                    children: [
                      for (var i = 0; i < tasks.length; i++) ...[
                        _TodayTaskCard(
                          task: tasks[i],
                          isOverdue: DateTime(
                            tasks[i].deadline!.year,
                            tasks[i].deadline!.month,
                            tasks[i].deadline!.day,
                          ).isBefore(today),
                          tint: tint,
                        ),
                        if (i < tasks.length - 1)
                          const SizedBox(height: AppSpacing.xs),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),

              // Quick Notes + Shortcut to Create a Note
              DudeSectionHeader(
                title: 'Quick Notes',
                actionText: 'View all',
                onAction: onOpenNotes,
              ),
              const SizedBox(height: AppSpacing.xs),
              notesAsync.when(
                loading: () => const DudeCard(
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => DudeCard(
                  child: Text(
                    error.toString(),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
                data: (notes) {
                  final recent = notes.take(2).toList();
                  return DudeCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (recent.isEmpty) ...[
                          Text(
                            'No notes yet',
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            'Capture a quick thought right from Today.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ] else ...[
                          for (var i = 0; i < recent.length; i++) ...[
                            Text(
                              recent[i].note.title.trim().isNotEmpty
                                  ? recent[i].note.title
                                  : 'Untitled note',
                              style: theme.textTheme.titleSmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (recent[i].note.content.trim().isNotEmpty)
                              Text(
                                recent[i].note.content,
                                style: theme.textTheme.bodySmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            if (i < recent.length - 1)
                              const Divider(height: AppSpacing.md),
                          ],
                        ],
                        const SizedBox(height: AppSpacing.md),
                        DudeButton(
                          label: 'New Note',
                          icon: Icons.edit_note_rounded,
                          variant: DudeButtonVariant.secondary,
                          isFullWidth: true,
                          onPressed: () => showNoteEditorDialog(
                            context,
                            subjects: allSubjects,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayClassCard extends StatelessWidget {
  const _TodayClassCard({
    required this.session,
    required this.subject,
    required this.currentStatus,
    required this.onMark,
  });

  final EffectiveClassSession session;
  final Subject? subject;
  final String currentStatus;
  final ValueChanged<String> onMark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);
    final isLight = theme.brightness == Brightness.light;
    final tagColor = isLight
        ? dudeColors.skyBlue
        : dudeColors.skyBlue.withValues(alpha: 0.2);

    return DudeCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subject?.name ?? 'Subject #${session.subjectId}',
                      style: theme.textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${ScheduleRepository.formatMinutes(session.startTimeMinutes)} '
                      '– ${ScheduleRepository.formatMinutes(session.endTimeMinutes)}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (session.sourceType != 'regular')
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: tagColor,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  ),
                  child: Text(
                    switch (session.sourceType) {
                      TimetableExceptionType.substitute => 'Substitute',
                      TimetableExceptionType.rescheduled => 'Rescheduled',
                      TimetableExceptionType.extra => 'Extra',
                      _ => session.sourceType,
                    },
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              ChoiceChip(
                label: const Text('Present'),
                selected: currentStatus == AttendanceStatus.present,
                onSelected: (_) => onMark(AttendanceStatus.present),
              ),
              ChoiceChip(
                label: const Text('Absent'),
                selected: currentStatus == AttendanceStatus.absent,
                onSelected: (_) => onMark(AttendanceStatus.absent),
              ),
              ChoiceChip(
                label: const Text('Cancelled'),
                selected: currentStatus == AttendanceStatus.cancelled,
                onSelected: (_) => onMark(AttendanceStatus.cancelled),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TodayTaskCard extends StatelessWidget {
  const _TodayTaskCard({
    required this.task,
    required this.isOverdue,
    required this.tint,
  });

  final Task task;
  final bool isOverdue;
  final Color Function(Color) tint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);
    final (label, baseColor) = switch (task.priority) {
      TaskPriority.high => ('High', dudeColors.peach),
      TaskPriority.low => ('Low', dudeColors.mint),
      _ => ('Medium', dudeColors.skyBlue),
    };

    return DudeCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: theme.textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  isOverdue
                      ? 'Overdue · ${ScheduleRepository.toIsoDate(task.deadline!)}'
                      : 'Due today',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isOverdue ? theme.colorScheme.error : null,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: tint(baseColor),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
