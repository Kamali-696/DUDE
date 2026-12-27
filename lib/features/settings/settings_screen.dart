import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/dude_card.dart';
import '../../core/widgets/dude_empty_state.dart';
import '../../core/widgets/dude_gradient_background.dart';
import '../../core/widgets/dude_section_header.dart';
import '../../core/widgets/dude_text_field.dart';
import '../notifications/providers/notification_providers.dart';
import '../schedule/data/schedule_repository.dart';
import 'data/settings_repository.dart';
import 'providers/settings_providers.dart';

/// Settings screen (Phase 11 foundation) for attendance threshold and
/// notification / morning briefing preferences. Scheduling is added later.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  Future<void> _editThreshold(
    BuildContext context,
    WidgetRef ref,
    double current,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _ThresholdDialog(initialValue: current),
    );
  }

  Future<void> _pickBriefingTime(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: settings.morningBriefingHour,
        minute: settings.morningBriefingMinute,
      ),
    );
    if (picked == null) return;
    await ref
        .read(appSettingsProvider.notifier)
        .setMorningBriefingTime(hour: picked.hour, minute: picked.minute);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(appSettingsProvider);
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);

    return DudeGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Settings'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: 'Back',
            onPressed: onBack,
          ),
        ),
        body: SafeArea(
          top: false,
          child: settingsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => DudeEmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load settings',
              description: error.toString(),
            ),
            data: (settings) {
              final notifier = ref.read(appSettingsProvider.notifier);
              final briefingEnabled =
                  settings.notificationsEnabled &&
                  settings.morningBriefingEnabled;

              return ListView(
                padding: AppSpacing.screenPadding,
                children: [
                  const DudeSectionHeader(title: 'Attendance'),
                  const SizedBox(height: AppSpacing.xs),
                  DudeCard(
                    onTap: () => _editThreshold(
                      context,
                      ref,
                      settings.minAttendanceThreshold,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Minimum Attendance Threshold',
                                style: theme.textTheme.titleSmall,
                              ),
                              Text(
                                'Used across overall attendance checks',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          '${settings.minAttendanceThreshold.toStringAsFixed(0)}%',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: dudeColors.secondaryText,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  const DudeSectionHeader(title: 'Notifications'),
                  const SizedBox(height: AppSpacing.xs),
                  DudeCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    child: Column(
                      children: [
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Enable Notifications'),
                          subtitle: const Text(
                            'Controls briefings, tasks, and personal reminders',
                          ),
                          value: settings.notificationsEnabled,
                          onChanged: (enabled) async {
                            if (enabled) {
                              await ref
                                  .read(notificationSchedulerProvider)
                                  .requestPermissions();
                            }
                            await notifier.setNotificationsEnabled(enabled);
                          },
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Morning Briefing'),
                          subtitle: Text(
                            'Daily summary at '
                            '${ScheduleRepository.formatMinutes(settings.morningBriefingMinutes)}',
                          ),
                          value: settings.morningBriefingEnabled,
                          onChanged: settings.notificationsEnabled
                              ? notifier.setMorningBriefingEnabled
                              : null,
                        ),
                        const Divider(height: 1),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          enabled: briefingEnabled,
                          leading: const Icon(Icons.schedule_rounded),
                          title: const Text('Briefing Time'),
                          trailing: Text(
                            ScheduleRepository.formatMinutes(
                              settings.morningBriefingMinutes,
                            ),
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: briefingEnabled
                                  ? theme.colorScheme.primary
                                  : dudeColors.secondaryText,
                            ),
                          ),
                          onTap: briefingEnabled
                              ? () => _pickBriefingTime(context, ref, settings)
                              : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  const DudeSectionHeader(title: 'Morning Briefing Content'),
                  const SizedBox(height: AppSpacing.xs),
                  DudeCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    child: Column(
                      children: [
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text("Today's Schedule"),
                          value: settings.briefingIncludeSchedule,
                          onChanged: briefingEnabled
                              ? notifier.setBriefingIncludeSchedule
                              : null,
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Pending Tasks'),
                          value: settings.briefingIncludeTasks,
                          onChanged: briefingEnabled
                              ? notifier.setBriefingIncludeTasks
                              : null,
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Attendance Summary'),
                          value: settings.briefingIncludeAttendance,
                          onChanged: briefingEnabled
                              ? notifier.setBriefingIncludeAttendance
                              : null,
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Daily Motivation'),
                          value: settings.briefingIncludeMotivation,
                          onChanged: briefingEnabled
                              ? notifier.setBriefingIncludeMotivation
                              : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  DudeSectionHeader(
                    title: 'Personal Reminders',
                    actionText: 'Add',
                    onAction: () => showDialog<void>(
                      context: context,
                      builder: (_) => const _AddPersonalReminderDialog(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _PersonalRemindersSection(
                    notificationsEnabled: settings.notificationsEnabled,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ThresholdDialog extends ConsumerStatefulWidget {
  const _ThresholdDialog({required this.initialValue});

  final double initialValue;

  @override
  ConsumerState<_ThresholdDialog> createState() => _ThresholdDialogState();
}

class _ThresholdDialogState extends ConsumerState<_ThresholdDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialValue.toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final parsed = double.tryParse(_controller.text.trim());
    if (parsed == null || parsed < 0 || parsed > 100) {
      setState(() => _error = 'Enter a number from 0 to 100.');
      return;
    }
    await ref
        .read(appSettingsProvider.notifier)
        .setMinAttendanceThreshold(parsed);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Minimum Attendance'),
      content: DudeTextField(
        controller: _controller,
        label: 'Threshold (%)',
        hint: '75',
        keyboardType: TextInputType.number,
        errorText: _error,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}

class _PersonalRemindersSection extends ConsumerWidget {
  const _PersonalRemindersSection({required this.notificationsEnabled});

  final bool notificationsEnabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remindersAsync = ref.watch(personalRemindersProvider);
    final theme = Theme.of(context);

    return remindersAsync.when(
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
      data: (reminders) {
        if (reminders.isEmpty) {
          return DudeCard(
            child: Text(
              'No personal reminders yet. Tap Add to schedule a daily nudge.',
              style: theme.textTheme.bodySmall,
            ),
          );
        }
        return DudeCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: Column(
            children: [
              for (var i = 0; i < reminders.length; i++) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(reminders[i].title),
                  subtitle: Text(
                    ScheduleRepository.formatMinutes(reminders[i].timeMinutes),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Switch(
                        value: reminders[i].enabled,
                        onChanged: notificationsEnabled
                            ? (v) => ref
                                  .read(personalRemindersProvider.notifier)
                                  .toggleReminder(reminders[i].id, enabled: v)
                            : null,
                      ),
                      IconButton(
                        tooltip: 'Delete reminder',
                        icon: const Icon(Icons.delete_outline_rounded, size: 20),
                        onPressed: () => ref
                            .read(personalRemindersProvider.notifier)
                            .deleteReminder(reminders[i].id),
                      ),
                    ],
                  ),
                ),
                if (i < reminders.length - 1) const Divider(height: 1),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _AddPersonalReminderDialog extends ConsumerStatefulWidget {
  const _AddPersonalReminderDialog();

  @override
  ConsumerState<_AddPersonalReminderDialog> createState() =>
      _AddPersonalReminderDialogState();
}

class _AddPersonalReminderDialogState
    extends ConsumerState<_AddPersonalReminderDialog> {
  final _titleController = TextEditingController();
  int _hour = 20;
  int _minute = 0;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _hour, minute: _minute),
    );
    if (picked == null) return;
    setState(() {
      _hour = picked.hour;
      _minute = picked.minute;
    });
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Enter a reminder title.');
      return;
    }
    await ref
        .read(personalRemindersProvider.notifier)
        .addReminder(title: title, hour: _hour, minute: _minute);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Personal Reminder'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DudeTextField(
            controller: _titleController,
            label: 'Title',
            hint: 'e.g. Drink water & stretch',
            errorText: _error,
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: _pickTime,
            icon: const Icon(Icons.schedule_rounded, size: 18),
            label: Text(
              'Time: ${ScheduleRepository.formatMinutes(_hour * 60 + _minute)}',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Add')),
      ],
    );
  }
}
