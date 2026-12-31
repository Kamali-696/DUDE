import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/platform/dude_platform.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/dude_intro.dart';
import '../features/attendance/providers/attendance_providers.dart';
import '../features/home_widget/providers/home_widget_providers.dart';
import '../features/notifications/providers/notification_providers.dart';
import '../features/schedule/providers/schedule_providers.dart';
import '../features/settings/providers/settings_providers.dart';
import '../features/today/providers/today_providers.dart';
import 'router/app_router.dart';
import 'router/app_routes.dart';

class DudeApp extends ConsumerStatefulWidget {
  const DudeApp({super.key, this.router, this.showIntro = false});

  /// Optional router override for tests or custom initial routes.
  final GoRouter? router;

  /// Plays the ";DUDE" loading animation while the app gets ready.
  final bool showIntro;

  @override
  ConsumerState<DudeApp> createState() => _DudeAppState();
}

class _DudeAppState extends ConsumerState<DudeApp> {
  late final GoRouter _router = widget.router ?? AppRouter.createRouter();

  /// The app often stays in memory overnight; re-read today's date whenever it
  /// returns to the foreground so Today never shows yesterday.
  late final AppLifecycleListener _lifecycle;
  late DateTime _day;
  late bool _introVisible = widget.showIntro;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _day = DateTime(now.year, now.month, now.day);
    _lifecycle = AppLifecycleListener(onResume: _onResume);
    _openWidgetRoute();
    if (!widget.showIntro) askForNotificationsOnce(ref);
  }

  void _onResume() {
    _refreshDates();
    ref.invalidate(notificationAccessProvider);
    _openWidgetRoute();
  }

  /// Opens the screen behind the part of the home screen widget that was
  /// tapped.
  Future<void> _openWidgetRoute() async {
    const allowed = {
      AppRoutes.todayPath,
      AppRoutes.attendancePath,
      AppRoutes.tasksPath,
    };
    final route = await ref.read(dudePlatformProvider).takeRoute();
    if (mounted && allowed.contains(route)) _router.go(route!);
  }

  void _finishIntro() {
    setState(() => _introVisible = false);
    askForNotificationsOnce(ref);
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
    ref.watch(homeWidgetSyncProvider);

    return MaterialApp.router(
      title: 'Dude – Your Smart Personal Assistant',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ref.watch(themeModeProvider),
      routerConfig: _router,
      builder: (context, child) => Stack(
        fit: StackFit.expand,
        children: [
          child!,
          if (_introVisible)
            DudeIntro(
              ready: !ref.watch(appSettingsProvider).isLoading,
              onDone: _finishIntro,
            ),
        ],
      ),
    );
  }
}
