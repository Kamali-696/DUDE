import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
import '../../core/widgets/dude_mascot.dart';
import '../../core/widgets/dude_section_header.dart';
import '../schedule/data/holidays.dart';
import '../schedule/data/schedule_repository.dart';
import '../schedule/providers/schedule_providers.dart';
import '../schedule/widgets/exception_form_dialog.dart';
import 'data/attendance_insight.dart';
import 'data/attendance_repository.dart';
import 'providers/attendance_providers.dart';
import 'widgets/save_attendance.dart';

/// Marking options shared by Today and Attendance.
const attendanceChipOptions = [
  (AttendanceStatus.present, 'Present', DudeAccents.green),
  (AttendanceStatus.absent, 'Absent', DudeAccents.coral),
  (AttendanceStatus.cancelled, 'Cancelled', DudeAccents.slate),
];

/// Attendance Tracking screen (Phase 5).
///
/// Integrates with Phase 4's effective daily schedule so substitute, extra,
/// rescheduled, and cancelled classes are reflected automatically. Each class
/// or lab counts as 1 attendance unit, and unmarked classes remain pending.
class AttendanceScreen extends ConsumerWidget {
  const AttendanceScreen({super.key, this.onBackToToday});

  final VoidCallback? onBackToToday;

  Future<void> _addClass(
    BuildContext context, {
    required DateTime date,
    required List<Subject> subjects,
  }) => showDialog<void>(
    context: context,
    builder: (context) => ExceptionFormDialog(
      initialDate: date,
      subjects: subjects,
      dayEntries: const [],
    ),
  );

  /// Most recent day before [date] that has a class in the weekly timetable.
  static DateTime? _previousClassDay(
    DateTime date,
    List<TimetableEntry> entries,
    HolidayCalendar holidays,
  ) {
    final weekdays = {for (final e in entries) e.dayOfWeek};
    // Far enough back to get past a long break.
    for (var back = 1; back <= 120; back++) {
      final day = DateTime(date.year, date.month, date.day - back);
      if (weekdays.contains(day.weekday) && !holidays.isHoliday(day)) {
        return day;
      }
    }
    return null;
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
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            DudeFeatureHeader(
              title: 'Attendance',
              accent: DudeAccents.green,
              motif: DudeMotif.rings,
              child:
                  // Overall Attendance Summary Card
                  statsAsync.when(
                    loading: () => const SizedBox(height: 112),
                    error: (error, _) => DudeCard(
                      child: Text(
                        error.toString(),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                    data: (stats) => _OverallSummary(stats: stats),
                  ),
            ),
            const SizedBox(height: 16),
            // Separate list children, so off-screen sections build lazily.
            for (final section in <Widget>[
              // Date Switcher
              DudeDateSwitcher(
                date: selectedDate,
                caption: 'Tap to pick a date',
                onChanged: ref
                    .read(selectedAttendanceDateProvider.notifier)
                    .select,
              ),
              const SizedBox(height: AppSpacing.md),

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
                    final activeSubjects = [
                      for (final s in allSubjects)
                        if (!s.isArchived) s,
                    ];
                    final holidays =
                        ref.watch(holidaysProvider).asData?.value ??
                        const HolidayCalendar();
                    final holiday = holidays.nameFor(selectedDate);
                    final previousDay = _previousClassDay(
                      selectedDate,
                      ref.watch(allTimetableEntriesProvider).asData?.value ??
                          const [],
                      holidays,
                    );
                    return DudeCard(
                      padding: EdgeInsets.zero,
                      child: DudeEmptyState(
                        icon: Icons.fact_check_rounded,
                        look: MascotLook.relaxed,
                        badgeColor: DudeAccents.green.soft(context),
                        title: holiday == null
                            ? 'No classes scheduled'
                            : 'Holiday, no classes',
                        description: holiday != null
                            ? '$holiday. Nothing to mark on '
                                  '${FriendlyDates.short(selectedDate)}.'
                            : 'Your timetable has nothing on '
                                  '${FriendlyDates.short(selectedDate)}. Pick a '
                                  'class day, or add a class for just this date.',
                        action: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            if (previousDay != null)
                              DudeButton(
                                label:
                                    'Go to ${FriendlyDates.short(previousDay)}',
                                icon: Icons.history_rounded,
                                onPressed: () => ref
                                    .read(
                                      selectedAttendanceDateProvider.notifier,
                                    )
                                    .select(previousDay),
                              ),
                            if (activeSubjects.isNotEmpty)
                              DudeButton(
                                label: 'Add a class',
                                icon: Icons.add_rounded,
                                variant: DudeButtonVariant.secondary,
                                onPressed: () => _addClass(
                                  context,
                                  date: selectedDate,
                                  subjects: activeSubjects,
                                ),
                              ),
                          ],
                        ),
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
                          onSelectStatus: (status) => saveAttendance(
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

class _OverallSummary extends StatelessWidget {
  const _OverallSummary({required this.stats});

  final OverallAttendanceStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = DudeAccents.green.block(context).ink;
    final overall = stats.overall;
    final pct = overall.percentage;

    return Row(
      children: [
        DudeRing(
          size: 116,
          stroke: 14,
          value: (pct ?? 0) / 100,
          target: stats.defaultThreshold / 100,
          color: ink,
          track: ink.withValues(alpha: 0.15),
          child: Text(
            pct == null ? '—' : '${pct.toStringAsFixed(1)}%',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: ink,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Overall Attendance',
                style: theme.textTheme.labelLarge?.copyWith(color: ink),
              ),
              const SizedBox(height: 4),
              Text(
                AttendanceInsight.message(
                  present: overall.present,
                  absent: overall.absent,
                  threshold: stats.defaultThreshold,
                ),
                style: theme.textTheme.titleMedium?.copyWith(color: ink),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final label in [
                    'Present: ${overall.present}',
                    'Absent: ${overall.absent}',
                    'Cancelled: ${overall.cancelled}',
                  ])
                    DudeTag(
                      label: label,
                      background: ink.withValues(alpha: 0.12),
                      foreground: ink,
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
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
    final accent = DudeAccents.forId(session.subjectId);
    final source = switch (session.sourceType) {
      'regular' => null,
      TimetableExceptionType.substitute => 'Substitute',
      TimetableExceptionType.rescheduled => 'Rescheduled',
      TimetableExceptionType.extra => 'Extra',
      _ => session.sourceType,
    };

    return DudeCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _SubjectBlock(name: subject?.name ?? '?', accent: accent),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subject?.name ?? 'Subject #${session.subjectId}',
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '${ScheduleRepository.formatMinutes(session.startTimeMinutes)} '
                          '– ${ScheduleRepository.formatMinutes(session.endTimeMinutes)}',
                          style: theme.textTheme.bodySmall,
                        ),
                        if (session.isLab)
                          DudeTag.soft(
                            context,
                            label: 'Lab · 1 unit',
                            accent: DudeAccents.violet,
                          ),
                        if (source != null)
                          DudeTag.soft(
                            context,
                            label: source,
                            accent: DudeAccents.sun,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              // Once marked, the selected chip below already says it.
              if (currentStatus == AttendanceStatus.pending)
                DudeTag.soft(
                  context,
                  label: 'Pending',
                  accent: DudeAccents.sun,
                ),
            ],
          ),
          const SizedBox(height: 10),
          DudeAttendanceChips(
            options: attendanceChipOptions,
            selected: currentStatus,
            onSelected: onSelectStatus,
          ),
        ],
      ),
    );
  }
}

/// Rounded square with the subject's initials in its own colour.
class _SubjectBlock extends StatelessWidget {
  const _SubjectBlock({required this.name, required this.accent});

  final String name;
  final DudeAccent accent;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: accent.block(context).gradient,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Text(
        name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase(),
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
          color: accent.block(context).ink,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
  );
}

class _SubjectStatsCard extends StatelessWidget {
  const _SubjectStatsCard({required this.item});

  final SubjectAttendanceStats item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pct = item.percentage;
    final below = item.meetsThreshold == false;
    final accent = DudeAccents.forId(item.subject.id);
    final barColor = below ? DudeAccents.coral.color : accent.color;
    final code = item.subject.code;

    return DudeCard(
      child: Row(
        children: [
          DudeRing(
            size: 72,
            stroke: 9,
            value: (pct ?? 0) / 100,
            target: item.effectiveThreshold / 100,
            color: barColor,
            track: (below ? DudeAccents.coral : accent).soft(context),
            child: Text(
              pct == null ? '—' : '${pct.toStringAsFixed(1)}%',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.subject.name,
                  style: theme.textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  AttendanceInsight.message(
                    present: item.summary.present,
                    absent: item.summary.absent,
                    threshold: item.effectiveThreshold,
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: below ? theme.colorScheme.error : null,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (code != null && code.isNotEmpty)
                      DudeTag.soft(context, label: code, accent: accent),
                    DudeTag.soft(
                      context,
                      label:
                          '${item.summary.present}/'
                          '${item.summary.present + item.summary.absent} attended',
                      accent: DudeAccents.slate,
                    ),
                    if (item.subject.isArchived)
                      DudeTag.soft(
                        context,
                        label: 'Archived',
                        accent: DudeAccents.slate,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
