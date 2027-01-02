import '../../../core/database/app_database.dart';
import '../../attendance/data/attendance_repository.dart';
import '../../mood_space/data/mood_quotes.dart';
import '../../schedule/data/schedule_repository.dart';
import '../../settings/data/settings_repository.dart';
import '../../tasks/data/task_times.dart';

/// Formatted notification payload for the daily morning briefing.
class MorningBriefingContent {
  const MorningBriefingContent({required this.title, required this.body});

  final String title;
  final String body;
}

/// Represents an open gap between two scheduled sessions.
class FreePeriodGap {
  const FreePeriodGap({required this.startMinutes, required this.endMinutes});

  final int startMinutes;
  final int endMinutes;

  int get durationMinutes => endMinutes - startMinutes;
}

/// Builds the morning briefing summary purely from app data and user settings.
abstract final class MorningBriefingBuilder {
  static const int minFreeGapMinutes = 15;

  /// Finds free gaps of at least [minFreeGapMinutes] between consecutive
  /// ordered [EffectiveClassSession]s.
  static List<FreePeriodGap> findFreePeriods(
    List<EffectiveClassSession> orderedSessions,
  ) {
    final gaps = <FreePeriodGap>[];
    for (var i = 0; i < orderedSessions.length - 1; i++) {
      final currentEnd = orderedSessions[i].endTimeMinutes;
      final nextStart = orderedSessions[i + 1].startTimeMinutes;
      if (nextStart - currentEnd >= minFreeGapMinutes) {
        gaps.add(
          FreePeriodGap(startMinutes: currentEnd, endMinutes: nextStart),
        );
      }
    }
    return gaps;
  }

  /// Composes the title and body for the daily morning briefing respecting
  /// every content preference in [settings].
  static MorningBriefingContent build({
    required AppSettings settings,
    required List<EffectiveClassSession> todaySessions,
    required Map<int, Subject> subjects,
    required List<Task> dueTasks,
    required OverallAttendanceStats attendanceStats,
    String? motivationQuote,
    String? holiday,
  }) {
    final sections = <String>[];

    if (settings.briefingIncludeSchedule) {
      if (todaySessions.isEmpty) {
        sections.add(
          holiday == null
              ? 'Schedule: No classes today.'
              : 'Schedule: Holiday, no classes ($holiday).',
        );
      } else {
        final ordered = [...todaySessions]
          ..sort((a, b) => a.startTimeMinutes.compareTo(b.startTimeMinutes));
        final classSummary = ordered
            .map((s) {
              final name = subjects[s.subjectId]?.name ?? 'Class';
              return '$name (${ScheduleRepository.formatMinutes(s.startTimeMinutes)})';
            })
            .join(', ');
        sections.add('Schedule: $classSummary');

        final gaps = findFreePeriods(ordered);
        if (gaps.isNotEmpty) {
          final gapSummary = gaps
              .map(
                (g) =>
                    '${ScheduleRepository.formatMinutes(g.startMinutes)}'
                    '–${ScheduleRepository.formatMinutes(g.endMinutes)}',
              )
              .join(', ');
          sections.add('Free periods: $gapSummary');
        }
      }
    }

    if (settings.briefingIncludeTasks) {
      if (dueTasks.isEmpty) {
        sections.add('Tasks: No due tasks today.');
      } else {
        final preview = dueTasks
            .take(2)
            .map(
              (t) =>
                  t.timeLabel == null ? t.title : '${t.title} (${t.timeLabel})',
            )
            .join(', ');
        final suffix = dueTasks.length > 2
            ? ' +${dueTasks.length - 2} more'
            : '';
        sections.add('Tasks (${dueTasks.length} due): $preview$suffix');
      }
    }

    if (settings.briefingIncludeAttendance) {
      final pct = attendanceStats.overall.percentage;
      if (pct == null) {
        sections.add('Attendance: No classes marked yet.');
      } else {
        sections.add(
          'Attendance: ${pct.toStringAsFixed(1)}% '
          '(target ${attendanceStats.defaultThreshold.toStringAsFixed(0)}%)',
        );
      }
    }

    if (settings.briefingIncludeMotivation) {
      final quote =
          motivationQuote ?? MoodQuotes.byMood[MoodType.energetic]!.first;
      sections.add('Tip: $quote');
    }

    final body = sections.isEmpty
        ? 'Have a calm, productive day!'
        : sections.join('\n');

    return MorningBriefingContent(title: 'Good morning from Dude', body: body);
  }
}
