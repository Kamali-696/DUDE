import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/dude_card.dart';
import '../../core/widgets/dude_empty_state.dart';
import '../../core/widgets/dude_gradient_background.dart';
import '../../core/widgets/dude_section_header.dart';
import '../schedule/data/schedule_repository.dart';
import '../schedule/providers/schedule_providers.dart';
import 'data/attendance_repository.dart';
import 'providers/attendance_providers.dart';

/// Attendance Tracking screen (Phase 5).
///
/// Integrates with Phase 4's effective daily schedule so substitute, extra,
/// rescheduled, and cancelled classes are reflected automatically. Each class
/// or lab counts as 1 attendance unit, and unmarked classes remain pending.
class AttendanceScreen extends ConsumerWidget {
  const AttendanceScreen({super.key, this.onBackToToday});

  final VoidCallback? onBackToToday;

  Future<void> _mark(
    BuildContext context,
    WidgetRef ref, {
    required DateTime date,
    required EffectiveClassSession session,
    required String status,
  }) async {
    await ref
        .read(attendanceRepositoryProvider)
        .markAttendance(date: date, session: session, status: status);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedAttendanceDateProvider);
    final statsAsync = ref.watch(overallAttendanceStatsProvider);
    final scheduleAsync = ref.watch(attendanceEffectiveScheduleProvider);
    final dayRecordsAsync = ref.watch(dateAttendanceRecordsProvider);
    final allSubjectsAsync = ref.watch(allSubjectsProvider);

    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);
    final allSubjects = allSubjectsAsync.asData?.value ?? const [];
    final subjectMap = {for (final s in allSubjects) s.id: s};
    final dayRecords = dayRecordsAsync.asData?.value ?? const [];

    return DudeGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Attendance')),
        body: SafeArea(
          top: false,
          bottom: false,
          child: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              // Overall Attendance Summary Card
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
                data: (stats) => _OverallAttendanceCard(stats: stats),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Date Switcher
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
                          .read(selectedAttendanceDateProvider.notifier)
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
                                .read(selectedAttendanceDateProvider.notifier)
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
                              'Tap to pick a date',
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
                          .read(selectedAttendanceDateProvider.notifier)
                          .select(selectedDate.add(const Duration(days: 1))),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Daily Effective Schedule & Marking
              const DudeSectionHeader(title: 'Daily Classes'),
              const SizedBox(height: AppSpacing.xs),
              scheduleAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => DudeCard(
                  padding: EdgeInsets.zero,
                  child: DudeEmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Could not load classes',
                    description: error.toString(),
                  ),
                ),
                data: (sessions) {
                  if (sessions.isEmpty) {
                    return DudeCard(
                      padding: EdgeInsets.zero,
                      child: DudeEmptyState(
                        icon: Icons.fact_check_rounded,
                        badgeColor: theme.brightness == Brightness.light
                            ? dudeColors.mint
                            : dudeColors.mint.withValues(alpha: 0.2),
                        title: 'No classes scheduled',
                        description:
                            'Add recurring periods or extra classes in '
                            'Schedule to mark attendance for this date.',
                      ),
                    );
                  }

                  return Column(
                    children: [
                      for (var i = 0; i < sessions.length; i++) ...[
                        _SessionAttendanceCard(
                          session: sessions[i],
                          subject: subjectMap[sessions[i].subjectId],
                          currentStatus:
                              AttendanceRepository.findRecordForSession(
                                dayRecords,
                                sessions[i],
                                isoDate: ScheduleRepository.toIsoDate(
                                  selectedDate,
                                ),
                              )?.status ??
                              AttendanceStatus.pending,
                          onSelectStatus: (status) => _mark(
                            context,
                            ref,
                            date: selectedDate,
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

              // Subject-wise Breakdown
              const DudeSectionHeader(title: 'Subject Breakdown'),
              const SizedBox(height: AppSpacing.xs),
              statsAsync.when(
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
                data: (stats) {
                  if (stats.bySubject.isEmpty) {
                    return DudeCard(
                      child: Text(
                        'No subjects yet. Add subjects in Schedule to track '
                        'attendance percentages.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: dudeColors.secondaryText,
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: [
                      for (var i = 0; i < stats.bySubject.length; i++) ...[
                        _SubjectStatsCard(item: stats.bySubject[i]),
                        if (i < stats.bySubject.length - 1)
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

class _OverallAttendanceCard extends StatelessWidget {
  const _OverallAttendanceCard({required this.stats});

  final OverallAttendanceStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);
    final pct = stats.overall.percentage;
    final pctText = pct == null ? '—' : '${pct.toStringAsFixed(1)}%';
    final progress = pct == null ? 0.0 : (pct / 100).clamp(0.0, 1.0);

    return DudeCard(
      gradient: dudeColors.cardGradient,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Overall Attendance',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: dudeColors.secondaryText,
                  ),
                ),
              ),
              Text(pctText, style: theme.textTheme.headlineMedium),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: theme.colorScheme.surface.withValues(alpha: 0.6),
              valueColor: AlwaysStoppedAnimation<Color>(
                pct == null || pct >= 75.0
                    ? theme.colorScheme.primary
                    : theme.colorScheme.error,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xxs,
            children: [
              Text(
                'Present: ${stats.overall.present}',
                style: theme.textTheme.bodySmall,
              ),
              Text(
                'Absent: ${stats.overall.absent}',
                style: theme.textTheme.bodySmall,
              ),
              Text(
                'Cancelled: ${stats.overall.cancelled}',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SessionAttendanceCard extends StatelessWidget {
  const _SessionAttendanceCard({
    required this.session,
    required this.subject,
    required this.currentStatus,
    required this.onSelectStatus,
  });

  final EffectiveClassSession session;
  final Subject? subject;
  final String currentStatus;
  final ValueChanged<String> onSelectStatus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);
    final isLight = theme.brightness == Brightness.light;

    final statusLabel = switch (currentStatus) {
      AttendanceStatus.present => 'Present',
      AttendanceStatus.absent => 'Absent',
      AttendanceStatus.cancelled => 'Cancelled',
      _ => 'Pending',
    };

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
                    const SizedBox(height: AppSpacing.xxs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xxs,
                      children: [
                        Text(
                          '${ScheduleRepository.formatMinutes(session.startTimeMinutes)} '
                          '– ${ScheduleRepository.formatMinutes(session.endTimeMinutes)}',
                          style: theme.textTheme.bodySmall,
                        ),
                        if (session.isLab)
                          _SmallBadge(
                            label: 'Lab · 1 unit',
                            color: isLight
                                ? dudeColors.mint
                                : dudeColors.mint.withValues(alpha: 0.2),
                          ),
                        if (session.sourceType != 'regular')
                          _SmallBadge(
                            label: _sourceLabel(session.sourceType),
                            color: isLight
                                ? dudeColors.skyBlue
                                : dudeColors.skyBlue.withValues(alpha: 0.2),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              _SmallBadge(
                label: statusLabel,
                color: isLight
                    ? dudeColors.lavender
                    : dudeColors.lavender.withValues(alpha: 0.2),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              ChoiceChip(
                label: const Text('Present'),
                selected: currentStatus == AttendanceStatus.present,
                onSelected: (_) => onSelectStatus(AttendanceStatus.present),
              ),
              ChoiceChip(
                label: const Text('Absent'),
                selected: currentStatus == AttendanceStatus.absent,
                onSelected: (_) => onSelectStatus(AttendanceStatus.absent),
              ),
              ChoiceChip(
                label: const Text('Cancelled'),
                selected: currentStatus == AttendanceStatus.cancelled,
                onSelected: (_) => onSelectStatus(AttendanceStatus.cancelled),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _sourceLabel(String sourceType) {
    return switch (sourceType) {
      TimetableExceptionType.substitute => 'Substitute',
      TimetableExceptionType.rescheduled => 'Rescheduled',
      TimetableExceptionType.extra => 'Extra',
      _ => sourceType,
    };
  }
}

class _SubjectStatsCard extends StatelessWidget {
  const _SubjectStatsCard({required this.item});

  final SubjectAttendanceStats item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);
    final pct = item.percentage;
    final pctLabel = pct == null ? '—' : '${pct.toStringAsFixed(1)}%';
    final meets = item.meetsThreshold;
    final barColor = meets == false ? dudeColors.peach : dudeColors.mint;
    final trackColor = theme.brightness == Brightness.light
        ? dudeColors.border.withValues(alpha: 0.65)
        : dudeColors.border;

    return DudeCard(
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
                      item.subject.name,
                      style: theme.textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      [
                        if (item.subject.code != null &&
                            item.subject.code!.isNotEmpty)
                          item.subject.code!,
                        'Target ${item.subject.attendanceThreshold.toStringAsFixed(0)}%',
                        if (item.subject.isArchived) 'Archived',
                      ].join(' · '),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                pctLabel,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: meets == false
                      ? theme.colorScheme.error
                      : theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            child: LinearProgressIndicator(
              value: pct == null ? 0.0 : (pct / 100).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: trackColor,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'P: ${item.summary.present}  ·  A: ${item.summary.absent}  ·  '
            'C: ${item.summary.cancelled}',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _SmallBadge extends StatelessWidget {
  const _SmallBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurface,
        ),
      ),
    );
  }
}
