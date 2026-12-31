import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/platform/dude_platform.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_accents.dart';
import '../../core/widgets/dude_feature_header.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/dude_card.dart';
import '../../core/widgets/dude_empty_state.dart';
import '../../core/widgets/dude_gradient_background.dart';
import '../../core/widgets/dude_section_header.dart';
import '../../core/widgets/dude_text_field.dart';
import '../notifications/providers/notification_providers.dart';
import '../schedule/data/schedule_repository.dart';
import 'data/backup_repository.dart';
import 'data/settings_repository.dart';
import 'providers/backup_providers.dart';
import 'providers/settings_providers.dart';

/// Settings screen for attendance threshold, notifications, personal
/// reminders, and local backup & restore.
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
        body: settingsAsync.when(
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
              padding: EdgeInsets.zero,
              children: [
                DudeFeatureHeader(
                  title: 'Settings',
                  accent: DudeAccents.slate,
                  motif: DudeMotif.rings,
                  onBack: onBack,
                ),
                const SizedBox(height: 16),
                // Separate list children, so off-screen sections build lazily.
                for (final section in <Widget>[
                  const DudeSectionHeader(title: 'Appearance'),
                  const SizedBox(height: AppSpacing.xs),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('Auto'),
                        icon: Icon(Icons.brightness_auto_rounded),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Light'),
                        icon: Icon(Icons.wb_sunny_rounded),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Dark'),
                        icon: Icon(Icons.nightlight_round),
                      ),
                    ],
                    selected: {settings.themeMode},
                    showSelectedIcon: false,
                    expandedInsets: EdgeInsets.zero,
                    onSelectionChanged: (choice) =>
                        notifier.setThemeMode(choice.single),
                  ),
                  const SizedBox(height: AppSpacing.lg),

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
                        const _IconTile(
                          Icons.track_changes_rounded,
                          DudeAccents.green,
                        ),
                        const SizedBox(width: AppSpacing.md),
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
                          secondary: const _IconTile(
                            Icons.notifications_active_rounded,
                            DudeAccents.coral,
                          ),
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
                            ref.invalidate(notificationAccessProvider);
                          },
                        ),
                        if (settings.notificationsEnabled)
                          const _NotificationAccessTiles(),
                        const Divider(height: 1),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          secondary: const _IconTile(
                            Icons.wb_twilight_rounded,
                            DudeAccents.sun,
                          ),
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
                          leading: const _IconTile(
                            Icons.schedule_rounded,
                            DudeAccents.slate,
                          ),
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
                          secondary: const _IconTile(
                            Icons.calendar_today_rounded,
                            DudeAccents.blue,
                          ),
                          title: const Text("Today's Schedule"),
                          value: settings.briefingIncludeSchedule,
                          onChanged: briefingEnabled
                              ? notifier.setBriefingIncludeSchedule
                              : null,
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          secondary: const _IconTile(
                            Icons.task_alt_rounded,
                            DudeAccents.pink,
                          ),
                          title: const Text('Pending Tasks'),
                          value: settings.briefingIncludeTasks,
                          onChanged: briefingEnabled
                              ? notifier.setBriefingIncludeTasks
                              : null,
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          secondary: const _IconTile(
                            Icons.donut_large_rounded,
                            DudeAccents.green,
                          ),
                          title: const Text('Attendance Summary'),
                          value: settings.briefingIncludeAttendance,
                          onChanged: briefingEnabled
                              ? notifier.setBriefingIncludeAttendance
                              : null,
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          secondary: const _IconTile(
                            Icons.auto_awesome_rounded,
                            DudeAccents.violet,
                          ),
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
                  const SizedBox(height: AppSpacing.lg),

                  const DudeSectionHeader(title: 'Home Screen Widget'),
                  const SizedBox(height: AppSpacing.xs),
                  const _HomeWidgetSection(),
                  const SizedBox(height: AppSpacing.lg),

                  const DudeSectionHeader(title: 'Backup & Restore'),
                  const SizedBox(height: AppSpacing.xs),
                  const _BackupRestoreSection(),
                  const SizedBox(height: AppSpacing.xl),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: section,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Coloured icon square leading a settings row.
/// Shows what the phone is blocking, how to fix it, and a test button.
class _NotificationAccessTiles extends ConsumerWidget {
  const _NotificationAccessTiles();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(notificationAccessProvider).value;
    if (access == null) return const SizedBox.shrink();
    final client = ref.watch(localNotificationClientProvider);
    final error = Theme.of(context).colorScheme.error;

    Future<void> allow() async {
      // Android stops showing its question after two refusals; the settings
      // page is then the only way.
      if (!await client.requestPermissions()) {
        await client.openSystemSettings();
      }
      ref.invalidate(notificationAccessProvider);
    }

    Future<void> sendTest() async {
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      try {
        await ref.read(notificationSchedulerProvider).sendTest();
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Sent. Swipe down from the top to see it.'),
          ),
        );
      } catch (error) {
        messenger.showSnackBar(
          SnackBar(content: Text('Could not send it: $error')),
        );
      }
    }

    return Column(
      children: [
        const Divider(height: 1),
        if (!access.allowed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const _IconTile(
              Icons.notifications_off_rounded,
              DudeAccents.coral,
            ),
            title: Text(
              'Your phone is blocking Dude',
              style: TextStyle(color: error),
            ),
            subtitle: const Text('Allow notifications to get reminders'),
            trailing: FilledButton(
              onPressed: allow,
              child: const Text('Allow'),
            ),
          )
        else ...[
          if (!access.exact) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const _IconTile(Icons.timer_rounded, DudeAccents.sun),
              title: const Text('Reminders may be late'),
              subtitle: const Text(
                'Allow alarms so they arrive at the right minute',
              ),
              trailing: FilledButton(
                onPressed: () async {
                  await client.requestExact();
                  ref.invalidate(notificationAccessProvider);
                },
                child: const Text('Allow'),
              ),
            ),
            const Divider(height: 1),
          ],
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const _IconTile(Icons.send_rounded, DudeAccents.green),
            title: const Text('Send a test notification'),
            onTap: sendTest,
          ),
        ],
      ],
    );
  }
}

class _HomeWidgetSection extends ConsumerWidget {
  const _HomeWidgetSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DudeCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const _IconTile(Icons.widgets_rounded, DudeAccents.blue),
        title: const Text('Next class, at a glance'),
        subtitle: const Text('Also shows attendance and tasks due'),
        trailing: FilledButton(
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            if (await ref.read(dudePlatformProvider).pinWidget()) return;
            messenger
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(
                  content: Text(
                    'Hold an empty spot on your home screen, tap Widgets, '
                    'then choose Dude.',
                  ),
                ),
              );
          },
          child: const Text('Add'),
        ),
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile(this.icon, this.accent);

  final IconData icon;
  final DudeAccent accent;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      gradient: accent.block(context).gradient,
      borderRadius: BorderRadius.circular(13),
    ),
    child: Icon(icon, size: 20, color: accent.block(context).ink),
  );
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
      loading: () =>
          const DudeCard(child: Center(child: CircularProgressIndicator())),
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
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                        ),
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

class _BackupRestoreSection extends ConsumerStatefulWidget {
  const _BackupRestoreSection();

  @override
  ConsumerState<_BackupRestoreSection> createState() =>
      _BackupRestoreSectionState();
}

class _BackupRestoreSectionState extends ConsumerState<_BackupRestoreSection> {
  bool _isBusy = false;

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  Future<void> _exportBackup() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      final json = await ref.read(backupRepositoryProvider).exportJson();
      final fileName = BackupRepository.defaultFileName();
      final saved = await ref
          .read(backupFileServiceProvider)
          .saveBackup(fileName: fileName, jsonContent: json);
      if (saved) {
        _showMessage('Backup exported as $fileName.');
      }
    } catch (error) {
      _showMessage('Export failed: $error', isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _restoreBackup() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      final rawJson = await ref.read(backupFileServiceProvider).pickBackup();
      if (rawJson == null) return;

      final repo = ref.read(backupRepositoryProvider);
      final parsed = repo.parseAndValidate(rawJson);

      if (!mounted) return;
      setState(() => _isBusy = false);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => _RestoreConfirmDialog(summary: parsed.summary),
      );
      if (confirmed != true) return;

      if (!mounted) return;
      setState(() => _isBusy = true);
      await repo.restore(parsed);
      ref.invalidate(appSettingsProvider);
      ref.invalidate(personalRemindersProvider);
      _showMessage('Backup restored (${parsed.summary.totalRecords} records).');
    } on BackupFormatException catch (error) {
      _showMessage(
        'Invalid backup: ${error.message} Existing data was preserved.',
        isError: true,
      );
    } on FormatException {
      _showMessage(
        'Could not read the selected file. Existing data was preserved.',
        isError: true,
      );
    } catch (error) {
      _showMessage(
        'Restore failed: $error Existing data was preserved.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dudeColors = DudeColors.of(context);

    return DudeCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: Column(
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            enabled: !_isBusy,
            leading: const _IconTile(
              Icons.upload_file_rounded,
              DudeAccents.blue,
            ),
            title: const Text('Export Backup'),
            subtitle: const Text('Save a local JSON copy of all Dude data'),
            trailing: _isBusy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    Icons.chevron_right_rounded,
                    color: dudeColors.secondaryText,
                  ),
            onTap: _isBusy ? null : _exportBackup,
          ),
          const Divider(height: 1),
          ListTile(
            contentPadding: EdgeInsets.zero,
            enabled: !_isBusy,
            leading: const _IconTile(
              Icons.download_rounded,
              DudeAccents.violet,
            ),
            title: const Text('Restore Backup'),
            subtitle: const Text(
              'Validate and restore from a previously exported JSON file',
            ),
            trailing: Icon(
              Icons.chevron_right_rounded,
              color: dudeColors.secondaryText,
            ),
            onTap: _isBusy ? null : _restoreBackup,
          ),
        ],
      ),
    );
  }
}

class _RestoreConfirmDialog extends StatelessWidget {
  const _RestoreConfirmDialog({required this.summary});

  final BackupValidationSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Restore Backup?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This will replace all current local data with this backup:',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '• ${summary.subjects} subjects, '
            '${summary.timetableEntries} classes\n'
            '• ${summary.attendanceRecords} attendance records\n'
            '• ${summary.notes} notes, ${summary.tasks} tasks\n'
            '• ${summary.ideas} ideas, ${summary.moodEntries} mood entries\n'
            '• ${summary.settings} settings',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'If anything goes wrong, your existing data will be kept intact.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Restore'),
        ),
      ],
    );
  }
}
