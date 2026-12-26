import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/widgets/dude_gradient_background.dart';
import 'data/today_sample_data.dart';
import 'widgets/today_attendance_section.dart';
import 'widgets/today_greeting_header.dart';
import 'widgets/today_motivation_card.dart';
import 'widgets/today_notes_section.dart';
import 'widgets/today_schedule_section.dart';
import 'widgets/today_tasks_section.dart';

/// Main daily overview dashboard built with Phase 1 design system widgets.
///
/// Navigation callbacks are passed in from the router so this screen stays
/// decoupled from hardcoded route strings.
class TodayScreen extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return DudeGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              TodayGreetingHeader(now: now),
              const SizedBox(height: AppSpacing.md),
              const TodayMotivationCard(
                quote: TodaySampleData.motivationalQuote,
                caption: TodaySampleData.motivationalAuthor,
              ),
              const SizedBox(height: AppSpacing.lg),
              TodayScheduleSection(
                items: TodaySampleData.scheduleItems,
                onViewAll: onOpenSchedule,
              ),
              const SizedBox(height: AppSpacing.lg),
              TodayAttendanceSection(
                items: TodaySampleData.attendanceItems,
                onViewAll: onOpenAttendance,
              ),
              const SizedBox(height: AppSpacing.lg),
              TodayTasksSection(
                items: TodaySampleData.taskItems,
                onViewAll: onOpenTasks,
              ),
              const SizedBox(height: AppSpacing.lg),
              TodayNotesSection(
                items: TodaySampleData.noteItems,
                onViewAll: onOpenNotes,
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}
