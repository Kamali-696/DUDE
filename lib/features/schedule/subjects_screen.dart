import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/dude_button.dart';
import '../../core/widgets/dude_card.dart';
import '../../core/widgets/dude_empty_state.dart';
import '../../core/widgets/dude_gradient_background.dart';
import '../../core/widgets/dude_text_field.dart';
import 'data/schedule_repository.dart';
import 'providers/schedule_providers.dart';

/// Screen for creating, editing, and archiving academic [Subject]s.
class SubjectsScreen extends ConsumerStatefulWidget {
  const SubjectsScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  ConsumerState<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends ConsumerState<SubjectsScreen> {
  bool _showArchived = false;

  Future<void> _openSubjectDialog({Subject? existing}) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _SubjectFormDialog(existing: existing),
    );
  }

  Future<void> _toggleArchive(Subject subject) async {
    final repo = ref.read(scheduleRepositoryProvider);
    final nextArchived = !subject.isArchived;
    await repo.setSubjectArchived(subject.id, archived: nextArchived);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            nextArchived
                ? 'Archived "${subject.name}"'
                : 'Restored "${subject.name}"',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final subjectsAsync = ref.watch(allSubjectsProvider);
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);

    return DudeGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Subjects'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: 'Back',
            onPressed: widget.onBack,
          ),
          actions: [
            FilterChip(
              label: const Text('Archived'),
              selected: _showArchived,
              onSelected: (value) => setState(() => _showArchived = value),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openSubjectDialog(),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add Subject'),
        ),
        body: SafeArea(
          top: false,
          child: subjectsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => DudeEmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load subjects',
              description: error.toString(),
            ),
            data: (allSubjects) {
              final visible = _showArchived
                  ? allSubjects
                  : allSubjects.where((s) => !s.isArchived).toList();

              if (visible.isEmpty) {
                return Padding(
                  padding: AppSpacing.screenPadding,
                  child: DudeCard(
                    padding: EdgeInsets.zero,
                    child: DudeEmptyState(
                      icon: Icons.menu_book_rounded,
                      title: _showArchived
                          ? 'No subjects yet'
                          : 'No active subjects',
                      description:
                          'Add your subjects with optional codes and target '
                          'attendance thresholds (default 75%).',
                      action: DudeButton(
                        label: 'Add Subject',
                        icon: Icons.add_rounded,
                        onPressed: () => _openSubjectDialog(),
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
                itemCount: visible.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final subject = visible[index];
                  final thresholdText = subject.attendanceThreshold == null
                      ? 'Uses global target'
                      : 'Target ${subject.attendanceThreshold!.toStringAsFixed(0)}%';
                  final badgeBg = subject.isArchived
                      ? dudeColors.border.withValues(alpha: 0.4)
                      : (theme.brightness == Brightness.light
                            ? dudeColors.mint
                            : dudeColors.mint.withValues(alpha: 0.2));

                  return DudeCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      subject.name,
                                      style: theme.textTheme.titleMedium,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (subject.isArchived) ...[
                                    const SizedBox(width: AppSpacing.xs),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.xs,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: badgeBg,
                                        borderRadius: BorderRadius.circular(
                                          AppSpacing.radiusSm,
                                        ),
                                      ),
                                      child: Text(
                                        'Archived',
                                        style: theme.textTheme.labelSmall,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              Wrap(
                                spacing: AppSpacing.xs,
                                runSpacing: AppSpacing.xxs,
                                children: [
                                  if (subject.code != null &&
                                      subject.code!.isNotEmpty)
                                    Text(
                                      subject.code!,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  Text(
                                    thresholdText,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit subject',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () =>
                              _openSubjectDialog(existing: subject),
                        ),
                        IconButton(
                          tooltip: subject.isArchived
                              ? 'Unarchive subject'
                              : 'Archive subject',
                          icon: Icon(
                            subject.isArchived
                                ? Icons.unarchive_outlined
                                : Icons.archive_outlined,
                          ),
                          onPressed: () => _toggleArchive(subject),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SubjectFormDialog extends ConsumerStatefulWidget {
  const _SubjectFormDialog({this.existing});

  final Subject? existing;

  @override
  ConsumerState<_SubjectFormDialog> createState() => _SubjectFormDialogState();
}

class _SubjectFormDialogState extends ConsumerState<_SubjectFormDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _codeController;
  late final TextEditingController _thresholdController;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _codeController = TextEditingController(text: widget.existing?.code ?? '');
    _thresholdController = TextEditingController(
      text: widget.existing?.attendanceThreshold?.toStringAsFixed(0) ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _thresholdController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final rawThreshold = _thresholdController.text.trim();
    final double? parsedThreshold;
    if (rawThreshold.isEmpty) {
      parsedThreshold = null;
    } else {
      parsedThreshold = double.tryParse(rawThreshold);
      if (parsedThreshold == null) {
        setState(() => _error = 'Enter a valid number between 0 and 100.');
        return;
      }
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final repo = ref.read(scheduleRepositoryProvider);
      if (widget.existing == null) {
        await repo.createSubject(
          name: _nameController.text,
          code: _codeController.text,
          attendanceThreshold: parsedThreshold,
        );
      } else {
        await repo.updateSubject(
          existing: widget.existing!,
          name: _nameController.text,
          code: _codeController.text,
          attendanceThreshold: parsedThreshold,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } on ScheduleValidationException catch (e) {
      setState(() {
        _error = e.message;
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final theme = Theme.of(context);

    return AlertDialog(
      title: Text(isEdit ? 'Edit Subject' : 'Add Subject'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DudeTextField(
              controller: _nameController,
              label: 'Subject Name',
              hint: 'e.g. Data Structures',
            ),
            const SizedBox(height: AppSpacing.md),
            DudeTextField(
              controller: _codeController,
              label: 'Subject Code (optional)',
              hint: 'e.g. CS301',
            ),
            const SizedBox(height: AppSpacing.md),
            DudeTextField(
              controller: _thresholdController,
              label: 'Attendance Threshold (%)',
              hint: 'Global default',
              helperText: 'Leave blank to follow Settings default (even 75% can be explicit).',
              keyboardType: TextInputType.number,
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
