import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/attendance/providers/attendance_providers.dart';
import '../features/notifications/providers/notification_providers.dart';
import '../features/schedule/providers/schedule_providers.dart';
import '../features/settings/providers/settings_providers.dart';
import '../features/today/providers/today_providers.dart';
import 'router/app_router.dart';

class DudeApp extends ConsumerStatefulWidget {
  const DudeApp({super.key, this.router});

  /// Optional router override for tests or custom initial routes.
  final GoRouter? router;

  @override
  ConsumerState<DudeApp> createState() => _DudeAppState();
}

class _DudeAppState extends ConsumerState<DudeApp> {
  late final GoRouter _router = widget.router ?? AppRouter.createRouter();

  /// The app often stays in memory overnight; re-read today's date whenever it
  /// returns to the foreground so Today never shows yesterday.
  late final AppLifecycleListener _lifecycle;
  late DateTime _day;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _day = DateTime(now.year, now.month, now.day);
    _lifecycle = AppLifecycleListener(onResume: _refreshDates);
  }

  void _refreshDates() {
    ref.invalidate(todayDateProvider);
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    if (day == _day) return;
    _day = day;
    // A new day: move the date pickers forward too, so attendance is never
    // marked against yesterday by accident.
    ref
      ..invalidate(selectedAttendanceDateProvider)
      ..invalidate(selectedExceptionDateProvider)
      ..invalidate(selectedWeekdayProvider);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    if (widget.router == null) {
      _router.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Keep local notifications synchronized with current app data.
    ref.watch(notificationSyncProvider);

    return MaterialApp.router(
      title: 'Dude – Your Smart Personal Assistant',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ref.watch(themeModeProvider),
      routerConfig: _router,
    );
  }
}
