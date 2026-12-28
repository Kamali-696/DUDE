import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_accents.dart';
import '../../core/widgets/dude_bits.dart';
import '../../core/widgets/dude_feature_header.dart';
import '../../core/widgets/dude_mascot.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/dude_button.dart';
import '../../core/widgets/dude_card.dart';
import '../../core/widgets/dude_empty_state.dart';
import '../../core/widgets/dude_gradient_background.dart';
import '../../core/widgets/dude_text_field.dart';
import 'data/ideas_repository.dart';
import 'providers/ideas_providers.dart';

/// Idea Vault screen (Phase 8) with local Drift CRUD, priority/status badges,
/// and category + status filtering.
class IdeaVaultScreen extends ConsumerWidget {
  const IdeaVaultScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  Future<void> _openEditor(BuildContext context, {Idea? existing}) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _IdeaEditorDialog(existing: existing),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Idea idea,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Idea'),
        content: Text('Are you sure you want to delete "${idea.title}"?'),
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
    await ref.read(ideasRepositoryProvider).deleteIdea(idea.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allIdeasAsync = ref.watch(allIdeasProvider);
    final filteredAsync = ref.watch(filteredIdeasProvider);
    final statusFilter = ref.watch(ideaStatusFilterProvider);
    final categoryFilter = ref.watch(ideaCategoryFilterProvider);
    final allIdeas = allIdeasAsync.asData?.value ?? const [];
    final categories = IdeasRepository.extractCategories(allIdeas);

    return DudeGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openEditor(context),
          icon: const Icon(Icons.add_rounded),
          label: const Text('New Idea'),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DudeFeatureHeader(
              title: 'Idea Vault',
              subtitle: allIdeas.isEmpty
                  ? 'Every big thing starts as a small spark.'
                  : '${allIdeas.length} '
                        '${allIdeas.length == 1 ? 'spark' : 'sparks'} saved',
              accent: DudeAccents.sun,
              motif: DudeMotif.burst,
              onBack: onBack,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final (value, label) in const [
                          (IdeaStatusFilter.all, 'All'),
                          (IdeaStatusFilter.notStarted, 'Not Started'),
                          (IdeaStatusFilter.inProgress, 'In Progress'),
                          (IdeaStatusFilter.completed, 'Completed'),
                        ]) ...[
                          ChoiceChip(
                            label: Text(label),
                            selected: statusFilter == value,
                            onSelected: (_) => ref
                                .read(ideaStatusFilterProvider.notifier)
                                .select(value),
                          ),
                          if (value != IdeaStatusFilter.completed)
                            const SizedBox(width: AppSpacing.xs),
                        ],
                      ],
                    ),
                  ),
                  // Category filter chips (shown when ideas exist)
                  if (categories.isNotEmpty)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: const Text('All Categories'),
                            selected: categoryFilter == null,
                            onSelected: (_) => ref
                                .read(ideaCategoryFilterProvider.notifier)
                                .select(null),
                          ),
                          for (final cat in categories) ...[
                            const SizedBox(width: AppSpacing.xs),
                            ChoiceChip(
                              label: Text(cat),
                              selected: categoryFilter == cat,
                              onSelected: (_) => ref
                                  .read(ideaCategoryFilterProvider.notifier)
                                  .select(cat),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: filteredAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => DudeEmptyState(
                  icon: Icons.error_outline_rounded,
                  title: 'Could not load ideas',
                  description: error.toString(),
                ),
                data: (ideas) {
                  if (ideas.isEmpty) {
                    final hasFilters =
                        statusFilter != IdeaStatusFilter.all ||
                        categoryFilter != null;
                    return SingleChildScrollView(
                      padding: AppSpacing.screenPadding,
                      child: DudeCard(
                        padding: EdgeInsets.zero,
                        child: DudeEmptyState(
                          icon: Icons.lightbulb_outline_rounded,
                          look: hasFilters
                              ? MascotLook.distracted
                              : MascotLook.energetic,
                          badgeColor: DudeAccents.sun.soft(context),
                          title: hasFilters
                              ? 'No matching ideas'
                              : 'No ideas yet',
                          description: hasFilters
                              ? 'Try clearing or changing your filters.'
                              : 'Capture sparks, organize by category, and '
                                    'track them from idea to completion.',
                          action: hasFilters
                              ? null
                              : DudeButton(
                                  label: 'Create Idea',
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
                    itemCount: ideas.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final idea = ideas[index];
                      return DudeEntrance(
                        key: ValueKey(idea.id),
                        index: index,
                        child: _IdeaCard(
                          idea: idea,
                          onTap: () => _openEditor(context, existing: idea),
                          onDelete: () => _confirmDelete(context, ref, idea),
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

class _IdeaCard extends StatelessWidget {
  const _IdeaCard({
    required this.idea,
    required this.onTap,
    required this.onDelete,
  });

  final Idea idea;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);
    final accent = DudeAccents.forId(idea.id);
    final (priorityLabel, priorityAccent) = switch (idea.priority) {
      IdeaPriority.low => ('Low', DudeAccents.green),
      IdeaPriority.high => ('High', DudeAccents.coral),
      _ => ('Medium', DudeAccents.blue),
    };
    final stage = switch (idea.status) {
      IdeaStatus.completed => 3,
      IdeaStatus.inProgress => 2,
      _ => 1,
    };

    return DudeCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: accent.block(context).gradient,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              stage == 3
                  ? Icons.rocket_launch_rounded
                  : Icons.lightbulb_rounded,
              color: accent.block(context).ink,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  idea.title,
                  style: theme.textTheme.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (idea.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    idea.description,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: dudeColors.secondaryText,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 10),
                // Three-step journey from spark to shipped.
                Row(
                  children: [
                    for (var i = 1; i <= 3; i++)
                      Expanded(
                        child: Container(
                          height: 6,
                          margin: const EdgeInsets.only(right: 4),
                          decoration: BoxDecoration(
                            color: i <= stage
                                ? accent.color
                                : accent.soft(context),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    const SizedBox(width: 6),
                    Text(
                      IdeasRepository.statusLabel(idea.status),
                      style: theme.textTheme.labelMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    DudeTag.soft(
                      context,
                      label: idea.category,
                      accent: DudeAccents.slate,
                    ),
                    DudeTag.soft(
                      context,
                      label: priorityLabel,
                      accent: priorityAccent,
                      icon: Icons.flag_rounded,
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Delete idea',
            icon: const Icon(Icons.delete_outline_rounded, size: 20),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _IdeaEditorDialog extends ConsumerStatefulWidget {
  const _IdeaEditorDialog({this.existing});

  final Idea? existing;

  @override
  ConsumerState<_IdeaEditorDialog> createState() => _IdeaEditorDialogState();
}

class _IdeaEditorDialogState extends ConsumerState<_IdeaEditorDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _categoryController;
  late String _priority;
  late String _status;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _descriptionController = TextEditingController(
      text: existing?.description ?? '',
    );
    _categoryController = TextEditingController(
      text: existing?.category ?? 'General',
    );
    _priority = existing?.priority ?? IdeaPriority.medium;
    _status = switch (existing?.status) {
      IdeaStatus.inProgress => IdeaStatus.inProgress,
      IdeaStatus.completed => IdeaStatus.completed,
      _ => IdeaStatus.inbox,
    };
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final repo = ref.read(ideasRepositoryProvider);
      if (widget.existing == null) {
        await repo.createIdea(
          title: _titleController.text,
          description: _descriptionController.text,
          category: _categoryController.text,
          priority: _priority,
          status: _status,
        );
      } else {
        await repo.updateIdea(
          existing: widget.existing!,
          title: _titleController.text,
          description: _descriptionController.text,
          category: _categoryController.text,
          priority: _priority,
          status: _status,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } on IdeaValidationException catch (e) {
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
      title: Text(isEdit ? 'Edit Idea' : 'New Idea'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DudeTextField(
              controller: _titleController,
              label: 'Title',
              hint: 'e.g. Smart study timer',
            ),
            const SizedBox(height: AppSpacing.md),
            DudeTextField(
              controller: _descriptionController,
              label: 'Description (optional)',
              hint: 'Capture the details...',
              maxLines: 3,
            ),
            const SizedBox(height: AppSpacing.md),
            DudeTextField(
              controller: _categoryController,
              label: 'Category',
              hint: 'e.g. App, Study, Project',
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _priority,
              decoration: const InputDecoration(labelText: 'Priority'),
              items: const [
                DropdownMenuItem(value: IdeaPriority.low, child: Text('Low')),
                DropdownMenuItem(
                  value: IdeaPriority.medium,
                  child: Text('Medium'),
                ),
                DropdownMenuItem(value: IdeaPriority.high, child: Text('High')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _priority = value);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'Status'),
              items: const [
                DropdownMenuItem(
                  value: IdeaStatus.inbox,
                  child: Text('Not Started'),
                ),
                DropdownMenuItem(
                  value: IdeaStatus.inProgress,
                  child: Text('In Progress'),
                ),
                DropdownMenuItem(
                  value: IdeaStatus.completed,
                  child: Text('Completed'),
                ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _status = value);
              },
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
