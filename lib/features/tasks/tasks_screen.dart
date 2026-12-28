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

    final overdue =
        !task.isCompleted &&
        task.deadline != null &&
        FriendlyDates.daysBetween(DateTime.now(), task.deadline!) < 0;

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
                          label: task.isCompleted
                              ? FriendlyDates.short(task.deadline!)
                              : FriendlyDates.due(task.deadline!),
                          accent: overdue
                              ? DudeAccents.coral
                              : DudeAccents.slate,
                          icon: Icons.event_rounded,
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
  DateTime? _deadline;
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
    _deadline = widget.existing?.deadline;
  }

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
      initialDate: _deadline ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _deadline = picked);
    }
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
          deadline: _deadline,
          priority: _priority,
        );
      } else {
        await repo.updateTask(
          existing: widget.existing!,
          title: _titleController.text,
          description: _descriptionController.text,
          deadline: _deadline,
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
              hint: 'e.g. Submit OS assignment',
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
                      _deadline == null
                          ? 'Set due date'
                          : 'Due ${ScheduleRepository.toIsoDate(_deadline!)}',
                    ),
                  ),
                ),
                if (_deadline != null)
                  IconButton(
                    tooltip: 'Clear due date',
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => setState(() => _deadline = null),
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
