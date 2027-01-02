import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_constants.dart';
import '../../core/theme/app_accents.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/friendly_dates.dart';
import '../../core/widgets/dude_bits.dart';
import '../../core/widgets/dude_button.dart';
import '../../core/widgets/dude_card.dart';
import '../../core/widgets/dude_gradient_background.dart';
import '../../core/widgets/dude_mascot.dart';
import '../../core/widgets/dude_section_header.dart';
import '../attendance/attendance_screen.dart' show attendanceChipOptions;
import '../attendance/data/attendance_insight.dart';
import '../attendance/data/attendance_repository.dart';
import '../attendance/providers/attendance_providers.dart';
import '../attendance/widgets/save_attendance.dart';
import '../mood_space/data/mood_quotes.dart';
import '../notes/notes_screen.dart';
import '../notes/providers/notes_providers.dart';
import '../schedule/data/schedule_repository.dart';
import '../schedule/providers/schedule_providers.dart';
import '../tasks/data/task_times.dart';
import '../tasks/providers/tasks_providers.dart';
import 'providers/today_providers.dart';
import 'widgets/today_sky_hero.dart';

/// Main daily overview dashboard wired to live Drift/Riverpod data.
class TodayScreen extends ConsumerStatefulWidget {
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

  /// Fixed clock for tests; the live clock is used when null.
  final DateTime? now;

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  /// Keeps the greeting, sky, and Now/Next markers honest while open.
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    if (widget.now == null) {
      _clock = Timer.periodic(
        const Duration(minutes: 1),
        (_) => setState(() {}),
      );
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  static String _summary(int classes, int tasks) {
    if (classes == 0 && tasks == 0) return 'Nothing due. The day is yours.';
    return [
      if (classes > 0) '$classes ${classes == 1 ? 'class' : 'classes'}',
      if (tasks > 0) '$tasks ${tasks == 1 ? 'task' : 'tasks'} due',
    ].join(' and ');
  }

  /// Same quote all day, a new one tomorrow.
  static String _quoteFor(DateTime day) {
    const quotes = MoodQuotes.byMood;
    final pool = [
      ...quotes[MoodType.energetic]!,
      ...quotes[MoodType.happy]!,
      ...quotes[MoodType.distracted]!,
    ];
    return pool[FriendlyDates.daysBetween(DateTime(2024), day) % pool.length];
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.now ?? DateTime.now();
    final minuteOfDay = now.hour * 60 + now.minute;
    final today = ref.watch(todayDateProvider);
    final isoDate = ScheduleRepository.toIsoDate(today);
    final scheduleAsync = ref.watch(todayEffectiveScheduleProvider);
    final dayRecordsAsync = ref.watch(todayAttendanceRecordsProvider);
    final statsAsync = ref.watch(overallAttendanceStatsProvider);
    final tasksAsync = ref.watch(todayPriorityTasksProvider);
    final notesAsync = ref.watch(notesWithImagesProvider);
    final allSubjects =
        ref.watch(allSubjectsProvider).asData?.value ?? const [];
    final subjectMap = {for (final s in allSubjects) s.id: s};
    final dayRecords = dayRecordsAsync.asData?.value ?? const [];

    final theme = Theme.of(context);
    final sessionsToday = scheduleAsync.asData?.value ?? const [];
    final dueTasks = tasksAsync.asData?.value ?? const [];
    final holiday = ref.watch(holidaysProvider).asData?.value.nameFor(today);
    final nextIndex = sessionsToday.indexWhere(
      (s) => s.startTimeMinutes > minuteOfDay,
    );
    final look = now.hour >= 22 || now.hour < 5
        ? MascotLook.sleepy
        : sessionsToday.isEmpty && dueTasks.isEmpty
        ? MascotLook.delighted
        : MascotLook.cheerful;

    return DudeGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          children: [
            TodaySkyHero(
              now: now,
              quote: _quoteFor(today),
              summary: _summary(sessionsToday.length, dueTasks.length),
              look: look,
            ),
            const SizedBox(height: 20),
            // Separate list children, so off-screen sections build lazily.
            for (final section in <Widget>[
              // Today's Effective Schedule + Quick Attendance Marking
              DudeSectionHeader(
                title: "Today's Schedule",
                actionText: 'View all',
                onAction: widget.onOpenSchedule,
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
                    return _QuietCard(
                      accent: DudeAccents.blue,
                      look: MascotLook.relaxed,
                      title: holiday == null
                          ? 'No classes today'
                          : 'Holiday, no classes',
                      message:
                          holiday ??
                          'Add periods or extra classes in Schedule.',
                    );
                  }
                  return Column(
                    children: [
                      for (var i = 0; i < sessions.length; i++) ...[
                        DudeEntrance(
                          index: i,
                          child: _TodayClassCard(
                            session: sessions[i],
                            moment:
                                minuteOfDay >= sessions[i].startTimeMinutes &&
                                    minuteOfDay < sessions[i].endTimeMinutes
                                ? 'Now'
                                : i == nextIndex
                                ? 'Up next'
                                : null,
                            subject: subjectMap[sessions[i].subjectId],
                            currentStatus:
                                AttendanceRepository.findRecordForSession(
                                  dayRecords,
                                  sessions[i],
                                  isoDate: isoDate,
                                )?.status ??
                                AttendanceStatus.pending,
                            onMark: (status) => saveAttendance(
                              context,
                              ref,
                              date: today,
                              session: sessions[i],
                              status: status,
                            ),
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
                onAction: widget.onOpenAttendance,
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
                  final overall = stats.overall;
                  final pct = overall.percentage;
                  final below = stats.meetsThreshold == false;
                  final block = (below ? DudeAccents.coral : DudeAccents.green)
                      .block(context);
                  return DudeCard(
                    onTap: widget.onOpenAttendance,
                    gradient: block.gradient,
                    child: Row(
                      children: [
                        DudeRing(
                          value: (pct ?? 0) / 100,
                          target: stats.defaultThreshold / 100,
                          color: block.ink,
                          track: block.ink.withValues(alpha: 0.16),
                          child: Text(
                            pct == null ? '—' : '${pct.toStringAsFixed(1)}%',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: block.ink,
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
                                AttendanceInsight.message(
                                  present: overall.present,
                                  absent: overall.absent,
                                  threshold: stats.defaultThreshold,
                                ),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: block.ink,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${overall.present} present, '
                                '${overall.absent} absent, '
                                '${overall.cancelled} cancelled',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: block.ink.withValues(alpha: 0.85),
                                ),
                              ),
                            ],
                          ),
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
                onAction: widget.onOpenTasks,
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
                    return const _QuietCard(
                      accent: DudeAccents.pink,
                      look: MascotLook.delighted,
                      title: 'All caught up',
                      message: 'No overdue or due-today pending tasks.',
                    );
                  }
                  return Column(
                    children: [
                      for (var i = 0; i < tasks.length; i++) ...[
                        _TodayTaskCard(
                          task: tasks[i],
                          now: now,
                          onDone: () => ref
                              .read(tasksRepositoryProvider)
                              .setCompleted(tasks[i].id, isCompleted: true),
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
                onAction: widget.onOpenNotes,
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
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (recent.isEmpty)
                        const _QuietCard(
                          accent: DudeAccents.sun,
                          look: MascotLook.cheerful,
                          title: 'No notes yet',
                          message: 'Capture a quick thought right from Today.',
                        )
                      else
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final (i, item) in recent.indexed) ...[
                                if (i > 0) const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: _MiniNote(
                                    note: item.note,
                                    onTap: () => showNoteEditorDialog(
                                      context,
                                      existing: item,
                                      subjects: allSubjects,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      const SizedBox(height: AppSpacing.sm),
                      DudeButton(
                        label: 'New Note',
                        icon: Icons.edit_note_rounded,
                        isFullWidth: true,
                        onPressed: () => showNoteEditorDialog(
                          context,
                          subjects: allSubjects,
                        ),
                      ),
                    ],
                  );
                },
              ),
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

/// Friendly one-line empty state for dashboard sections.
class _QuietCard extends StatelessWidget {
  const _QuietCard({
    required this.accent,
    required this.look,
    required this.title,
    required this.message,
  });

  final DudeAccent accent;
  final MascotLook look;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DudeCard(
      backgroundColor: accent.soft(context),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          DudeMascot(look: look, size: 68),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(message, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniNote extends StatelessWidget {
  const _MiniNote({required this.note, required this.onTap});

  final Note note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = DudeAccents.forId(note.id);
    return DudeCard(
      onTap: onTap,
      backgroundColor: accent.soft(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            note.title.trim().isNotEmpty ? note.title : 'Untitled note',
            style: theme.textTheme.titleSmall?.copyWith(
              color: accent.onSurface(context),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (note.content.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              note.content,
              style: theme.textTheme.bodySmall,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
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
    this.moment,
  });

  final EffectiveClassSession session;
  final Subject? subject;
  final String currentStatus;
  final ValueChanged<String> onMark;

  /// `Now` / `Up next` marker.
  final String? moment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = DudeAccents.forId(session.subjectId);
    final block = accent.block(context);
    final start = ScheduleRepository.formatMinutes(session.startTimeMinutes)
        .split(' ');
    final source = switch (session.sourceType) {
      'regular' => null,
      TimetableExceptionType.substitute => 'Substitute',
      TimetableExceptionType.rescheduled => 'Rescheduled',
      TimetableExceptionType.extra => 'Extra',
      _ => session.sourceType,
    };

    return DudeCard(
      padding: const EdgeInsets.all(8),
      borderColor: moment == 'Now' ? accent.color : null,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 68,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                gradient: block.gradient,
                borderRadius: BorderRadius.circular(20),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      start.first,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: block.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      start.last,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: block.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            subject?.name ?? 'Subject #${session.subjectId}',
                            style: theme.textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (moment != null)
                          DudeTag(
                            label: moment!,
                            background: moment == 'Now'
                                ? block.color
                                : accent.soft(context),
                            foreground: moment == 'Now'
                                ? block.ink
                                : accent.onSurface(context),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Until ${ScheduleRepository.formatMinutes(session.endTimeMinutes)}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                        if (source != null) ...[
                          const SizedBox(width: 8),
                          Flexible(
                            child: DudeTag.soft(
                              context,
                              label: source,
                              accent: DudeAccents.sun,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    DudeAttendanceChips(
                      options: attendanceChipOptions,
                      selected: currentStatus,
                      onSelected: onMark,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayTaskCard extends StatelessWidget {
  const _TodayTaskCard({
    required this.task,
    required this.now,
    required this.onDone,
  });

  final Task task;
  final DateTime now;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (label, accent) = switch (task.priority) {
      TaskPriority.high => ('High', DudeAccents.coral),
      TaskPriority.low => ('Low', DudeAccents.green),
      _ => ('Medium', DudeAccents.blue),
    };
    final isOverdue = task.isOverdue(now);

    return DudeCard(
      padding: const EdgeInsets.fromLTRB(4, 6, 14, 6),
      child: Row(
        children: [
          Checkbox(
            value: false,
            shape: const CircleBorder(),
            side: BorderSide(color: accent.color, width: 2.5),
            onChanged: (_) => onDone(),
            semanticLabel: 'Mark ${task.title} complete',
          ),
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
                  task.whenLabel(now),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isOverdue ? theme.colorScheme.error : null,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          DudeTag.soft(context, label: label, accent: accent),
        ],
      ),
    );
  }
}
