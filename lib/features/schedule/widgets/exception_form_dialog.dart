import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_constants.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/dude_text_field.dart';
import '../data/schedule_repository.dart';
import '../providers/schedule_providers.dart';

/// Dialog for creating or editing a one-off [TimetableException] on a specific
/// date without modifying the recurring weekly timetable.
class ExceptionFormDialog extends ConsumerStatefulWidget {
  const ExceptionFormDialog({
    super.key,
    required this.initialDate,
    required this.subjects,
    required this.dayEntries,
    this.existing,
  });

  final DateTime initialDate;
  final List<Subject> subjects;
  final List<TimetableEntry> dayEntries;
  final TimetableException? existing;

  @override
  ConsumerState<ExceptionFormDialog> createState() =>
      _ExceptionFormDialogState();
}

class _ExceptionFormDialogState extends ConsumerState<ExceptionFormDialog> {
  late DateTime _date;
  late String _type;
  int? _entryId;
  int? _subjectId;
  late int _startMinutes;
  late int _endMinutes;
  late bool _isLab;
  late final TextEditingController _reasonController;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _date = existing != null
        ? DateTime.parse(existing.date)
        : widget.initialDate;
    _type = existing?.exceptionType ?? TimetableExceptionType.extra;
    _entryId =
        existing?.timetableEntryId ??
        (widget.dayEntries.isNotEmpty ? widget.dayEntries.first.id : null);
    _subjectId =
        existing?.subjectId ??
        (widget.subjects.isNotEmpty ? widget.subjects.first.id : null);
    _startMinutes = existing?.startTimeMinutes ?? 15 * 60;
    _endMinutes = existing?.endTimeMinutes ?? 16 * 60;
    _isLab = existing?.isLab ?? false;
    _reasonController = TextEditingController(text: existing?.reason ?? '');
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  bool get _needsEntry => _type != TimetableExceptionType.extra;

  bool get _needsSubject =>
      _type == TimetableExceptionType.extra ||
      _type == TimetableExceptionType.substitute;

  bool get _needsTime =>
      _type == TimetableExceptionType.extra ||
      _type == TimetableExceptionType.rescheduled;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _pickTime({required bool isStart}) async {
    final initial = isStart ? _startMinutes : _endMinutes;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
    );
    if (picked == null) return;
    final total = picked.hour * 60 + picked.minute;
    setState(() {
      if (isStart) {
        _startMinutes = total;
      } else {
        _endMinutes = total;
      }
      _error = null;
    });
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final repo = ref.read(scheduleRepositoryProvider);
      if (widget.existing == null) {
        await repo.createException(
          date: _date,
          exceptionType: _type,
          timetableEntryId: _needsEntry ? _entryId : null,
          subjectId: _needsSubject ? _subjectId : null,
          startTimeMinutes: _needsTime ? _startMinutes : null,
          endTimeMinutes: _needsTime ? _endMinutes : null,
          isLab: _needsTime ? _isLab : false,
          reason: _reasonController.text,
        );
      } else {
        await repo.updateException(
          existing: widget.existing!,
          date: _date,
          exceptionType: _type,
          timetableEntryId: _needsEntry ? _entryId : null,
          subjectId: _needsSubject ? _subjectId : null,
          startTimeMinutes: _needsTime ? _startMinutes : null,
          endTimeMinutes: _needsTime ? _endMinutes : null,
          isLab: _needsTime ? _isLab : false,
          reason: _reasonController.text,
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

  String _typeLabel(String type) {
    return switch (type) {
      TimetableExceptionType.extra => 'Extra Class',
      TimetableExceptionType.substitute => 'Substitute Class',
      TimetableExceptionType.rescheduled => 'Rescheduled Class',
      TimetableExceptionType.cancelled => 'Cancelled Class',
      _ => type,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subjectMap = {for (final s in widget.subjects) s.id: s.name};
    final isEdit = widget.existing != null;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Exception' : 'Add One-Off Exception'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.event_rounded, size: 18),
              label: Text('Date: ${ScheduleRepository.toIsoDate(_date)}'),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Exception Type'),
              items: [
                for (final t in TimetableExceptionType.all)
                  DropdownMenuItem(value: t, child: Text(_typeLabel(t))),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _type = value;
                    _error = null;
                  });
                }
              },
            ),
            if (_needsEntry) ...[
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<int>(
                initialValue: widget.dayEntries.any((e) => e.id == _entryId)
                    ? _entryId
                    : (widget.dayEntries.isNotEmpty
                          ? widget.dayEntries.first.id
                          : null),
                decoration: const InputDecoration(
                  labelText: 'Scheduled Period',
                ),
                items: [
                  for (final e in widget.dayEntries)
                    DropdownMenuItem(
                      value: e.id,
                      child: Text(
                        '${subjectMap[e.subjectId] ?? 'Subject'} '
                        '(${ScheduleRepository.formatMinutes(e.startTimeMinutes)})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => _entryId = value),
              ),
            ],
            if (_needsSubject) ...[
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<int>(
                initialValue: widget.subjects.any((s) => s.id == _subjectId)
                    ? _subjectId
                    : (widget.subjects.isNotEmpty
                          ? widget.subjects.first.id
                          : null),
                decoration: InputDecoration(
                  labelText: _type == TimetableExceptionType.substitute
                      ? 'Substitute Subject'
                      : 'Subject',
                ),
                items: [
                  for (final s in widget.subjects)
                    DropdownMenuItem(
                      value: s.id,
                      child: Text(s.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (value) => setState(() => _subjectId = value),
              ),
            ],
            if (_needsTime) ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickTime(isStart: true),
                      icon: const Icon(Icons.schedule_rounded, size: 18),
                      label: Text(
                        ScheduleRepository.formatMinutes(_startMinutes),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickTime(isStart: false),
                      icon: const Icon(Icons.schedule_rounded, size: 18),
                      label: Text(
                        ScheduleRepository.formatMinutes(_endMinutes),
                      ),
                    ),
                  ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Lab Period'),
                subtitle: const Text('Counts as 1 attendance unit'),
                value: _isLab,
                onChanged: (value) => setState(() => _isLab = value),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            DudeTextField(
              controller: _reasonController,
              label: 'Reason / Note (optional)',
              hint: 'e.g. Faculty swap or make-up lab',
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
