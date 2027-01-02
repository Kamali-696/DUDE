import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_accents.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/friendly_dates.dart';
import '../../../core/widgets/dude_card.dart';
import '../../../core/widgets/dude_section_header.dart';
import '../../../core/widgets/dude_text_field.dart';
import '../data/holidays.dart';
import '../providers/schedule_providers.dart';

/// Lets the user choose weekly days off and add holidays by date.
class HolidaysSection extends ConsumerWidget {
  const HolidaysSection({super.key});

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final calendar =
        ref.watch(holidaysProvider).asData?.value ?? const HolidayCalendar();
    final repo = ref.watch(holidaysRepositoryProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DudeSectionHeader(
          title: 'Holidays',
          actionText: 'Add holiday',
          onAction: () => _openDialog(context),
        ),
        const SizedBox(height: AppSpacing.xs),
        DudeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Days off every week', style: theme.textTheme.titleSmall),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final (i, label) in _days.indexed)
                    FilterChip(
                      key: ValueKey('day-off-${i + 1}'),
                      label: Text(label),
                      selected: calendar.weekdays.contains(i + 1),
                      onSelected: (isOff) =>
                          repo.setWeekday(i + 1, isOff: isOff),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              if (calendar.breaks.isEmpty)
                Text(
                  'Add festivals and breaks to show no classes on those dates.',
                  style: theme.textTheme.bodySmall,
                ),
              for (final holiday in calendar.breaks)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.beach_access_rounded,
                    color: DudeAccents.blue.onSurface(context),
                  ),
                  title: Text(holiday.name),
                  subtitle: Text(_dates(holiday)),
                  onTap: () => _openDialog(context, holiday: holiday),
                  trailing: IconButton(
                    tooltip: 'Delete ${holiday.name}',
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    onPressed: () async {
                      await repo.deleteBreak(holiday);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text('${holiday.name} removed'),
                            action: SnackBarAction(
                              label: 'Undo',
                              onPressed: () => repo.saveBreak(holiday),
                            ),
                          ),
                        );
                    },
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  static String _dates(Holiday h) => h.start == h.end
      ? FriendlyDates.short(h.start)
      : '${FriendlyDates.short(h.start)} – ${FriendlyDates.short(h.end)}';

  Future<void> _openDialog(BuildContext context, {Holiday? holiday}) =>
      showDialog<void>(
        context: context,
        builder: (_) => _HolidayDialog(existing: holiday),
      );
}

class _HolidayDialog extends ConsumerStatefulWidget {
  const _HolidayDialog({this.existing});

  final Holiday? existing;

  @override
  ConsumerState<_HolidayDialog> createState() => _HolidayDialogState();
}

class _HolidayDialogState extends ConsumerState<_HolidayDialog> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late DateTime _start =
      widget.existing?.start ?? ref.read(selectedExceptionDateProvider);
  late DateTime _end = widget.existing?.end ?? _start;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pick({required bool isStart}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _start : _end,
      firstDate: isStart ? DateTime(2020) : _start,
      lastDate: DateTime(2035, 12, 31),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start = picked;
        if (_end.isBefore(picked)) _end = picked;
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final name = _name.text.trim();
    await ref
        .read(holidaysRepositoryProvider)
        .saveBreak(
          Holiday(
            name: name.isEmpty ? 'Holiday' : name,
            start: _start,
            end: _end,
          ),
          replacing: widget.existing,
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return AlertDialog(
      title: Text(isEdit ? 'Edit Holiday' : 'New Holiday'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DudeTextField(
              controller: _name,
              label: 'Name (optional)',
              hint: 'e.g. Diwali break',
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: () => _pick(isStart: true),
              icon: const Icon(Icons.event_rounded, size: 18),
              label: Text('First day: ${FriendlyDates.short(_start)}'),
            ),
            const SizedBox(height: AppSpacing.xs),
            OutlinedButton.icon(
              onPressed: () => _pick(isStart: false),
              icon: const Icon(Icons.event_rounded, size: 18),
              label: Text('Last day: ${FriendlyDates.short(_end)}'),
            ),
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
