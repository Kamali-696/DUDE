import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/schedule_repository.dart';
import '../providers/schedule_providers.dart';

/// Dialog for creating or editing a recurring weekly [TimetableEntry].
class PeriodFormDialog extends ConsumerStatefulWidget {
  const PeriodFormDialog({
    super.key,
    required this.initialDayOfWeek,
    required this.subjects,
    this.existing,
  });

  final int initialDayOfWeek;
  final List<Subject> subjects;
  final TimetableEntry? existing;

  @override
  ConsumerState<PeriodFormDialog> createState() => _PeriodFormDialogState();
}

class _PeriodFormDialogState extends ConsumerState<PeriodFormDialog> {
  static const Map<int, String> _weekdays = {
    1: 'Monday',
    2: 'Tuesday',
    3: 'Wednesday',
    4: 'Thursday',
    5: 'Friday',
    6: 'Saturday',
    7: 'Sunday',
  };

  late int _dayOfWeek;
  late int _subjectId;
  late int _startMinutes;
  late int _endMinutes;
  late bool _isLab;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _dayOfWeek = widget.existing?.dayOfWeek ?? widget.initialDayOfWeek;
    _subjectId = widget.existing?.subjectId ?? widget.subjects.first.id;
    _startMinutes = widget.existing?.startTimeMinutes ?? 9 * 60;
    _endMinutes = widget.existing?.endTimeMinutes ?? 10 * 60;
    _isLab = widget.existing?.isLab ?? false;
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
        await repo.createTimetableEntry(
          dayOfWeek: _dayOfWeek,
          subjectId: _subjectId,
          startTimeMinutes: _startMinutes,
          endTimeMinutes: _endMinutes,
          isLab: _isLab,
        );
      } else {
        await repo.updateTimetableEntry(
          existing: widget.existing!,
          dayOfWeek: _dayOfWeek,
          subjectId: _subjectId,
          startTimeMinutes: _startMinutes,
          endTimeMinutes: _endMinutes,
          isLab: _isLab,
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
    final theme = Theme.of(context);
    final isEdit = widget.existing != null;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Period' : 'Add Period'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<int>(
              initialValue: _subjectId,
              decoration: const InputDecoration(labelText: 'Subject'),
              items: [
                for (final subject in widget.subjects)
                  DropdownMenuItem(
                    value: subject.id,
                    child: Text(subject.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _subjectId = value);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<int>(
              initialValue: _dayOfWeek,
              decoration: const InputDecoration(labelText: 'Weekday'),
              items: [
                for (final entry in _weekdays.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _dayOfWeek = value);
              },
            ),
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
                    label: Text(ScheduleRepository.formatMinutes(_endMinutes)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Lab Period'),
              subtitle: const Text('Counts as 1 attendance unit'),
              value: _isLab,
              onChanged: (value) => setState(() => _isLab = value),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.xs),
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
