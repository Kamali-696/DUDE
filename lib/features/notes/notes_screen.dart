import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/dude_button.dart';
import '../../core/widgets/dude_card.dart';
import '../../core/widgets/dude_empty_state.dart';
import '../../core/widgets/dude_gradient_background.dart';
import '../../core/widgets/dude_text_field.dart';
import '../schedule/providers/schedule_providers.dart';
import 'data/notes_repository.dart';
import 'providers/notes_providers.dart';

/// Opens the shared Notes create/edit dialog so other screens (like Today)
/// can create notes without duplicating editor logic.
Future<void> showNoteEditorDialog(
  BuildContext context, {
  NoteWithImages? existing,
  required List<Subject> subjects,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) =>
        _NoteEditorDialog(existing: existing, subjects: subjects),
  );
}

/// Notes screen (Phase 6) with local Drift persistence, search, up to 3
/// optional image paths per note, and delete confirmation.
class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key, this.onBackToToday});

  final VoidCallback? onBackToToday;

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openEditor({NoteWithImages? existing}) async {
    final subjects = ref.read(allSubjectsProvider).asData?.value ?? const [];
    await showNoteEditorDialog(context, existing: existing, subjects: subjects);
  }

  Future<void> _confirmDelete(Note note) async {
    final label = note.title.trim().isNotEmpty ? note.title : 'this note';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Note'),
        content: Text('Are you sure you want to delete "$label"?'),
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
    await ref.read(notesRepositoryProvider).deleteNote(note.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Note deleted')));
  }

  @override
  Widget build(BuildContext context) {
    final notesAsync = ref.watch(filteredNotesProvider);
    final query = ref.watch(notesSearchQueryProvider);
    final allSubjects = ref.watch(allSubjectsProvider).asData?.value ?? const [];
    final subjectMap = {for (final s in allSubjects) s.id: s.name};
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);

    return DudeGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Notes')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openEditor(),
          icon: const Icon(Icons.add_rounded),
          label: const Text('New Note'),
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                child: DudeTextField(
                  controller: _searchController,
                  hint: 'Search notes...',
                  prefixIcon: Icons.search_rounded,
                  suffixIcon: query.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            ref.read(notesSearchQueryProvider.notifier).clear();
                          },
                        )
                      : null,
                  onChanged: (value) => ref
                      .read(notesSearchQueryProvider.notifier)
                      .update(value),
                ),
              ),
              Expanded(
                child: notesAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => DudeEmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Could not load notes',
                    description: error.toString(),
                  ),
                  data: (items) {
                    if (items.isEmpty) {
                      final isSearching = query.trim().isNotEmpty;
                      return Padding(
                        padding: AppSpacing.screenPadding,
                        child: DudeCard(
                          padding: EdgeInsets.zero,
                          child: DudeEmptyState(
                            icon: isSearching
                                ? Icons.search_off_rounded
                                : Icons.sticky_note_2_rounded,
                            badgeColor: theme.brightness == Brightness.light
                                ? dudeColors.peach
                                : dudeColors.peach.withValues(alpha: 0.2),
                            title: isSearching
                                ? 'No matching notes'
                                : 'No notes yet',
                            description: isSearching
                                ? 'Try a different keyword or clear the search.'
                                : 'Capture quick thoughts, summaries, and up '
                                      'to ${NotesRepository.maxImagesPerNote} '
                                      'images per note.',
                            action: isSearching
                                ? null
                                : DudeButton(
                                    label: 'Create Note',
                                    icon: Icons.add_rounded,
                                    onPressed: () => _openEditor(),
                                  ),
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.xs,
                        AppSpacing.md,
                        96,
                      ),
                      itemCount: items.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        final subjectName = item.note.subjectId == null
                            ? null
                            : subjectMap[item.note.subjectId!];
                        return _NoteCard(
                          item: item,
                          subjectName: subjectName,
                          onTap: () => _openEditor(existing: item),
                          onDelete: () => _confirmDelete(item.note),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.item,
    required this.subjectName,
    required this.onTap,
    required this.onDelete,
  });

  final NoteWithImages item;
  final String? subjectName;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dudeColors = DudeColors.of(context);
    final isLight = theme.brightness == Brightness.light;
    final hasTitle = item.note.title.trim().isNotEmpty;

    return DudeCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  hasTitle ? item.note.title : 'Untitled note',
                  style: theme.textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                tooltip: 'Delete note',
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                onPressed: onDelete,
              ),
            ],
          ),
          if (item.note.content.trim().isNotEmpty) ...[
            Text(
              item.note.content,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: dudeColors.secondaryText,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xxs,
            children: [
              if (subjectName != null)
                _MetaBadge(
                  label: subjectName!,
                  color: isLight
                      ? dudeColors.skyBlue
                      : dudeColors.skyBlue.withValues(alpha: 0.2),
                ),
              if (item.imagePaths.isNotEmpty)
                _MetaBadge(
                  label:
                      '${item.imagePaths.length}/${NotesRepository.maxImagesPerNote} images',
                  color: isLight
                      ? dudeColors.peach
                      : dudeColors.peach.withValues(alpha: 0.2),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetaBadge extends StatelessWidget {
  const _MetaBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurface,
        ),
      ),
    );
  }
}

class _NoteEditorDialog extends ConsumerStatefulWidget {
  const _NoteEditorDialog({this.existing, required this.subjects});

  final NoteWithImages? existing;
  final List<Subject> subjects;

  @override
  ConsumerState<_NoteEditorDialog> createState() => _NoteEditorDialogState();
}

class _NoteEditorDialogState extends ConsumerState<_NoteEditorDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late List<String> _imagePaths;
  final List<String> _unsavedAddedPaths = [];
  int? _subjectId;
  String? _error;
  bool _picking = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.existing?.note.title ?? '',
    );
    _contentController = TextEditingController(
      text: widget.existing?.note.content ?? '',
    );
    _subjectId = widget.existing?.note.subjectId;
    _imagePaths = [...(widget.existing?.imagePaths ?? const [])];
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickImage({required bool fromCamera}) async {
    if (_imagePaths.length >= NotesRepository.maxImagesPerNote || _picking) {
      return;
    }

    setState(() {
      _picking = true;
      _error = null;
    });

    try {
      final picker = ref.read(noteImagePickerProvider);
      final savedPath = fromCamera
          ? await picker.pickFromCamera()
          : await picker.pickFromGallery();

      if (!mounted) return;
      if (savedPath != null) {
        if (_imagePaths.length >= NotesRepository.maxImagesPerNote) {
          await ref.read(noteImageStorageProvider).deleteImageFile(savedPath);
          setState(() {
            _error =
                'Maximum ${NotesRepository.maxImagesPerNote} images allowed per note.';
            _picking = false;
          });
          return;
        }
        setState(() {
          _imagePaths.add(savedPath);
          _unsavedAddedPaths.add(savedPath);
          _picking = false;
        });
      } else {
        setState(() => _picking = false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not add image: $e';
        _picking = false;
      });
    }
  }

  Future<void> _removeImageAt(int index) async {
    final removed = _imagePaths[index];
    setState(() {
      _imagePaths.removeAt(index);
      _error = null;
    });
    // If the user just added this image during this edit session and removes it
    // before saving, delete the newly copied file to avoid orphans.
    if (_unsavedAddedPaths.remove(removed)) {
      await ref.read(noteImageStorageProvider).deleteImageFile(removed);
    }
  }

  Future<void> _cancel() async {
    final storage = ref.read(noteImageStorageProvider);
    for (final path in _unsavedAddedPaths) {
      await storage.deleteImageFile(path);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final repo = ref.read(notesRepositoryProvider);
      if (widget.existing == null) {
        await repo.createNote(
          title: _titleController.text,
          content: _contentController.text,
          subjectId: _subjectId,
          imagePaths: _imagePaths,
        );
      } else {
        await repo.updateNote(
          existing: widget.existing!.note,
          title: _titleController.text,
          content: _contentController.text,
          subjectId: _subjectId,
          imagePaths: _imagePaths,
        );
      }
      _unsavedAddedPaths.clear();
      if (mounted) Navigator.of(context).pop();
    } on NoteValidationException catch (e) {
      setState(() {
        _error = e.message;
        _saving = false;
      });
    }
  }

  String _fileName(String path) {
    final idx = path.lastIndexOf(RegExp(r'[/\\]'));
    return idx == -1 ? path : path.substring(idx + 1);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = widget.existing != null;
    final atLimit = _imagePaths.length >= NotesRepository.maxImagesPerNote;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Note' : 'New Note'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DudeTextField(
              controller: _titleController,
              label: 'Title',
              hint: 'e.g. Lecture summary',
            ),
            const SizedBox(height: AppSpacing.md),
            DudeTextField(
              controller: _contentController,
              label: 'Content',
              hint: 'Write your note here...',
              maxLines: 4,
            ),
            if (widget.subjects.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<int?>(
                initialValue: widget.subjects.any((s) => s.id == _subjectId)
                    ? _subjectId
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Subject (optional)',
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('None'),
                  ),
                  for (final s in widget.subjects)
                    DropdownMenuItem<int?>(
                      value: s.id,
                      child: Text(s.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (value) => setState(() => _subjectId = value),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Text(
              'Images (${_imagePaths.length}/${NotesRepository.maxImagesPerNote})',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            if (_imagePaths.isNotEmpty) ...[
              for (var i = 0; i < _imagePaths.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
                  child: Row(
                    children: [
                      _ImageThumb(path: _imagePaths[i]),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          _fileName(_imagePaths[i]),
                          style: theme.textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove image',
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: _saving ? null : () => _removeImageAt(i),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.xs),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: (atLimit || _picking || _saving)
                        ? null
                        : () => _pickImage(fromCamera: true),
                    icon: const Icon(Icons.photo_camera_outlined, size: 18),
                    label: const Text('Camera'),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: (atLimit || _picking || _saving)
                        ? null
                        : () => _pickImage(fromCamera: false),
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: const Text('Gallery'),
                  ),
                ),
              ],
            ),
            if (atLimit) ...[
              const SizedBox(height: AppSpacing.xxs),
              Text(
                'Limit reached (${NotesRepository.maxImagesPerNote} images max).',
                style: theme.textTheme.bodySmall,
              ),
            ],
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
          onPressed: (_saving || _picking) ? null : _cancel,
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: (_saving || _picking) ? null : _save,
          child: Text(isEdit ? 'Save' : 'Add'),
        ),
      ],
    );
  }
}

class _ImageThumb extends StatelessWidget {
  const _ImageThumb({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    final file = File(path);
    if (file.existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        child: Image.file(
          file,
          width: 32,
          height: 32,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const Icon(Icons.image_outlined, size: 20),
        ),
      );
    }
    return const Icon(Icons.image_outlined, size: 20);
  }
}
