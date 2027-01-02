import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_accents.dart';
import '../../core/utils/friendly_dates.dart';
import '../../core/widgets/dude_bits.dart';
import '../../core/widgets/dude_feature_header.dart';
import '../../core/widgets/dude_mascot.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/dude_button.dart';
import '../../core/widgets/dude_card.dart';
import '../../core/widgets/dude_empty_state.dart';
import '../../core/widgets/dude_gradient_background.dart';
import '../../core/widgets/dude_text_field.dart';
import '../schedule/data/schedule_repository.dart';
import 'data/task_times.dart';
import 'data/tasks_repository.dart';
import 'providers/tasks_providers.dart';

/// Task Management screen (Phase 7) with CRUD, due dates, Low/Medium/High
/// priority tags, completion toggles, and pending/completed filters.
class TasksScreen extends ConsumerWidget {
  const TasksScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  Future<void> _openEditor(BuildContext context, {Task? existing}) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _TaskEditorDialog(existing: existing),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Task task,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Task'),
        content: Text('Are you sure you want to delete "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(tasksRepositoryProvider).deleteTask(task.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(taskFilterProvider);
    final tasksAsync = ref.watch(filteredTasksProvider);
    final all = ref.watch(allTasksProvider).asData?.value ?? const <Task>[];
    final done = all.where((t) => t.isCompleted).length;

    return DudeGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openEditor(context),
          icon: const Icon(Icons.add_rounded),
          label: const Text('New Task'),
        ),
        body: Column(
          children: [
            DudeFeatureHeader(
              title: 'Tasks',
              subtitle: all.isEmpty
                  ? 'Get it out of your head and onto the list.'
                  : '$done of ${all.length} done',
              accent: DudeAccents.pink,
              motif: DudeMotif.waves,
              onBack: onBack,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (all.isNotEmpty) ...[
                    _ProgressBar(value: done / all.length),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Pending'),
                          selected: filter == TaskFilter.pending,
                          onSelected: (_) => ref
                              .read(taskFilterProvider.notifier)
                              .select(TaskFilter.pending),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        ChoiceChip(
                          label: const Text('Completed'),
                          selected: filter == TaskFilter.completed,
                          onSelected: (_) => ref
                              .read(taskFilterProvider.notifier)
                              .select(TaskFilter.completed),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        ChoiceChip(
                          label: const Text('All'),
                          selected: filter == TaskFilter.all,
                          onSelected: (_) => ref
                              .read(taskFilterProvider.notifier)
                              .select(TaskFilter.all),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: tasksAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => DudeEmptyState(
                  icon: Icons.error_outline_rounded,
                  title: 'Could not load tasks',
                  description: error.toString(),
                ),
                data: (tasks) {
                  if (tasks.isEmpty) {
                    final emptyTitle = switch (filter) {
                      TaskFilter.pending => 'No pending tasks',
                      TaskFilter.completed => 'No completed tasks yet',
                      TaskFilter.all => 'No tasks yet',
                    };
                    return SingleChildScrollView(
                      padding: AppSpacing.screenPadding,
                      child: DudeCard(
                        padding: EdgeInsets.zero,
                        child: DudeEmptyState(
                          icon: Icons.check_circle_outline_rounded,
                          look: filter == TaskFilter.pending && done > 0
                              ? MascotLook.delighted
                              : MascotLook.cheerful,
                          badgeColor: DudeAccents.pink.soft(context),
                          title: emptyTitle,
                          description: filter == TaskFilter.completed
                              ? 'Tasks you check off will appear here.'
                              : 'Add assignments, reminders, and due dates '
                                    'with priority tags.',
                          action: filter == TaskFilter.completed
                              ? null
                              : DudeButton(
                                  label: 'Create Task',
                                  icon: Icons.add_rounded,
                                  onPressed: () => _openEditor(context),
                                ),
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.md,
                      96,
                    ),
                    itemCount: tasks.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final task = tasks[index];
                      return DudeEntrance(
                        key: ValueKey(task.id),
                        index: index,
                        child: _TaskCard(
                          task: task,
                          onToggleComplete: () => ref
                              .read(tasksRepositoryProvider)
                              .setCompleted(
                                task.id,
                                isCompleted: !task.isCompleted,
                              ),
                          onTap: () => _openEditor(context, existing: task),
                          onDelete: () => _confirmDelete(context, ref, task),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final ink = DudeAccents.pink.block(context).ink;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => LinearProgressIndicator(
        value: v,
        minHeight: 12,
        borderRadius: BorderRadius.circular(12),
        color: ink,
        backgroundColor: ink.withValues(alpha: 0.16),
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.onToggleComplete,
    required this.onTap,
    required this.onDelete,
  });

  final Task task;
  final VoidCallback onToggleComplete;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);

    final (priorityLabel, accent) = switch (task.priority) {
      TaskPriority.low => ('Low', DudeAccents.green),
      TaskPriority.high => ('High', DudeAccents.coral),
      _ => ('Medium', DudeAccents.blue),
    };

    final now = DateTime.now();
    final overdue = task.isOverdue(now);

    return DudeCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: task.isCompleted,
            shape: const CircleBorder(),
            side: BorderSide(color: accent.color, width: 2.5),
            activeColor: accent.color,
            checkColor: accent.ink,
            onChanged: (_) => onToggleComplete(),
            semanticLabel: 'Mark ${task.title} complete',
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      decoration: task.isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                      color: task.isCompleted ? dudeColors.secondaryText : null,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (task.description.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      task.description,
                      style: theme.textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xxs,
                    children: [
                      DudeTag.soft(
                        context,
                        label: priorityLabel,
                        accent: accent,
                        icon: Icons.flag_rounded,
                      ),
                      if (task.deadline != null)
                        DudeTag.soft(
                          context,
                          label: task.whenLabel(now),
                          accent: overdue
                              ? DudeAccents.coral
                              : DudeAccents.slate,
                          icon: task.hasTime
                              ? Icons.schedule_rounded
                              : Icons.event_rounded,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Delete task',
            icon: const Icon(Icons.delete_outline_rounded, size: 20),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _TaskEditorDialog extends ConsumerStatefulWidget {
  const _TaskEditorDialog({this.existing});

  final Task? existing;

  @override
  ConsumerState<_TaskEditorDialog> createState() => _TaskEditorDialogState();
}

class _TaskEditorDialogState extends ConsumerState<_TaskEditorDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late String _priority;
  DateTime? _date;
  TimeOfDay? _start;
  TimeOfDay? _end;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.existing?.title ?? '',
    );
    _descriptionController = TextEditingController(
      text: widget.existing?.description ?? '',
    );
    _priority = widget.existing?.priority ?? TaskPriority.medium;
    final existing = widget.existing;
    final deadline = existing?.deadline;
    if (deadline != null) {
      _date = DateTime(deadline.year, deadline.month, deadline.day);
      if (existing!.hasTime) _end = TimeOfDay.fromDateTime(deadline);
      final startsAt = existing.startsAt;
      if (startsAt != null) _start = TimeOfDay.fromDateTime(startsAt);
    }
  }

  static String _clock(TimeOfDay t) =>
      ScheduleRepository.formatMinutes(_minutes(t));

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  static int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  static TimeOfDay _fromMinutes(int minutes) {
    final m = minutes.clamp(0, 23 * 60 + 59);
    return TimeOfDay(hour: m ~/ 60, minute: m % 60);
  }

  DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime? _at(TimeOfDay? time) => _date == null || time == null
      ? null
      : DateTime(_date!.year, _date!.month, _date!.day, time.hour, time.minute);

  /// Picks the start, keeping the task's length (one hour for a new slot).
  Future<void> _pickStart() async {
    final picked = await showTimePicker(
      context: context,
      helpText: 'Start time',
      initialTime: _start ?? _fromMinutes((TimeOfDay.now().hour + 1) * 60),
    );
    if (picked == null) return;
    setState(() {
      final length = _start != null && _end != null
          ? _minutes(_end!) - _minutes(_start!)
          : 60;
      if (_start != null ||
          _end == null ||
          _minutes(_end!) <= _minutes(picked)) {
        _end = _fromMinutes(_minutes(picked) + length);
      }
      _start = picked;
      _date ??= _today();
      _error = null;
    });
  }

  Future<void> _pickEnd() async {
    final picked = await showTimePicker(
      context: context,
      helpText: 'End time',
      initialTime: _end ?? _fromMinutes((TimeOfDay.now().hour + 1) * 60),
    );
    if (picked == null) return;
    setState(() {
      if (_minutes(picked) == 0) {
        // 00:00 is the start of the day, so it can't end anything.
        _error = 'For the end of the day, choose 11:59 PM.';
        return;
      }
      _end = picked;
      _date ??= _today();
      _error = null;
    });
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final repo = ref.read(tasksRepositoryProvider);
      if (widget.existing == null) {
        await repo.createTask(
          title: _titleController.text,
          description: _descriptionController.text,
          deadline: _at(_end) ?? _date,
          startsAt: _at(_start),
          priority: _priority,
        );
      } else {
        await repo.updateTask(
          existing: widget.existing!,
          title: _titleController.text,
          description: _descriptionController.text,
          deadline: _at(_end) ?? _date,
          startsAt: _at(_start),
          priority: _priority,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } on TaskValidationException catch (e) {
      setState(() {
        _error = e.message;
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = widget.existing != null;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Task' : 'New Task'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DudeTextField(
              controller: _titleController,
              label: 'Title',
              hint: 'e.g. Java revision',
            ),
            const SizedBox(height: AppSpacing.md),
            DudeTextField(
              controller: _descriptionController,
              label: 'Description (optional)',
              hint: 'Add details or checklist notes...',
              maxLines: 3,
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _priority,
              decoration: const InputDecoration(labelText: 'Priority'),
              items: const [
                DropdownMenuItem(value: TaskPriority.low, child: Text('Low')),
                DropdownMenuItem(
                  value: TaskPriority.medium,
                  child: Text('Medium'),
                ),
                DropdownMenuItem(value: TaskPriority.high, child: Text('High')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _priority = value);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDueDate,
                    icon: const Icon(Icons.event_rounded, size: 18),
                    label: Text(
                      _date == null
                          ? 'Set date'
                          : FriendlyDates.dayWithRelative(_date!),
                    ),
                  ),
                ),
                if (_date != null)
                  IconButton(
                    tooltip: 'Clear date',
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => setState(() {
                      _date = null;
                      _start = null;
                      _end = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: _TimeButton(
                    label: _start == null
                        ? 'Start time'
                        : 'From ${_clock(_start!)}',
                    onPressed: _pickStart,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: _TimeButton(
                    label: _end == null
                        ? 'End time'
                        : '${_start == null ? 'By' : 'To'} ${_clock(_end!)}',
                    onPressed: _pickEnd,
                  ),
                ),
                if (_start != null || _end != null)
                  IconButton(
                    tooltip: 'Clear time',
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => setState(() {
                      _start = null;
                      _end = null;
                    }),
                  ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _error!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(isEdit ? 'Save' : 'Add'),
        ),
      ],
    );
  }
}

class _TimeButton extends StatelessWidget {
  const _TimeButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
    ),
    child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
  );
}
