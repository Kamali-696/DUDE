import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/database_constants.dart';
import '../../schedule/data/schedule_repository.dart';
import '../providers/attendance_providers.dart';

/// Saves a chip choice from Today or Attendance.
///
/// [AttendanceStatus.pending] removes the mark. Failures are always shown, so
/// a tap never silently does nothing.
Future<void> saveAttendance(
  BuildContext context,
  WidgetRef ref, {
  required DateTime date,
  required EffectiveClassSession session,
  required String status,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final repository = ref.read(attendanceRepositoryProvider);
  try {
    if (status == AttendanceStatus.pending) {
      await repository.clearAttendance(date: date, session: session);
    } else {
      await repository.markAttendance(
        date: date,
        session: session,
        status: status,
      );
    }
  } on Exception catch (error) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Could not save attendance: $error')),
      );
  }
}
