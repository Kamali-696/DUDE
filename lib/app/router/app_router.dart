import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/dude_bottom_nav_shell.dart';
import '../../features/attendance/attendance_screen.dart';
import '../../features/idea_vault/idea_vault_screen.dart';
import '../../features/mood_space/mood_space_screen.dart';
import '../../features/more/more_screen.dart';
import '../../features/notes/notes_screen.dart';
import '../../features/schedule/schedule_screen.dart';
import '../../features/schedule/subjects_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/tasks/tasks_screen.dart';
import '../../features/today/today_screen.dart';
import 'app_routes.dart';

/// Centralized GoRouter configuration for Dude.
///
/// Uses [StatefulShellRoute.indexedStack] for the 5 bottom navigation tabs so
/// each destination preserves its own state and scroll position. Secondary
/// screens (Tasks, Idea Vault, MoodSpace, Settings) open above the shell so
/// they have a natural back button and never clutter the bottom bar.
abstract final class AppRouter {
  static void _goBackOrToday(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(AppRoutes.todayName);
    }
  }

  /// Creates a fresh [GoRouter] instance (helpful for isolated widget tests).
  static GoRouter createRouter({
    String initialLocation = AppRoutes.todayPath,
    GlobalKey<NavigatorState>? navigatorKey,
  }) {
    final rootNavigatorKey =
        navigatorKey ?? GlobalKey<NavigatorState>(debugLabel: 'root');

    return GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: initialLocation,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return DudeBottomNavShell(navigationShell: navigationShell);
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.todayPath,
                  name: AppRoutes.todayName,
                  builder: (context, state) => TodayScreen(
                    onOpenSchedule: () =>
                        context.goNamed(AppRoutes.scheduleName),
                    onOpenAttendance: () =>
                        context.goNamed(AppRoutes.attendanceName),
                    onOpenTasks: () => context.pushNamed(AppRoutes.tasksName),
                    onOpenNotes: () => context.goNamed(AppRoutes.notesName),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.schedulePath,
                  name: AppRoutes.scheduleName,
                  builder: (context, state) => ScheduleScreen(
                    onOpenSubjects: () =>
                        context.pushNamed(AppRoutes.subjectsName),
                    onOpenAttendance: () =>
                        context.goNamed(AppRoutes.attendanceName),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.attendancePath,
                  name: AppRoutes.attendanceName,
                  builder: (context, state) => AttendanceScreen(
                    onBackToToday: () => context.goNamed(AppRoutes.todayName),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.notesPath,
                  name: AppRoutes.notesName,
                  builder: (context, state) => NotesScreen(
                    onBackToToday: () => context.goNamed(AppRoutes.todayName),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.morePath,
                  name: AppRoutes.moreName,
                  builder: (context, state) => MoreScreen(
                    onOpenTasks: () => context.pushNamed(AppRoutes.tasksName),
                    onOpenIdeaVault: () =>
                        context.pushNamed(AppRoutes.ideaVaultName),
                    onOpenMoodSpace: () =>
                        context.pushNamed(AppRoutes.moodSpaceName),
                    onOpenSettings: () =>
                        context.pushNamed(AppRoutes.settingsName),
                  ),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: AppRoutes.subjectsPath,
          name: AppRoutes.subjectsName,
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) =>
              SubjectsScreen(onBack: () => _goBackOrToday(context)),
        ),
        GoRoute(
          path: AppRoutes.tasksPath,
          name: AppRoutes.tasksName,
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) =>
              TasksScreen(onBack: () => _goBackOrToday(context)),
        ),
        GoRoute(
          path: AppRoutes.ideaVaultPath,
          name: AppRoutes.ideaVaultName,
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) =>
              IdeaVaultScreen(onBack: () => _goBackOrToday(context)),
        ),
        GoRoute(
          path: AppRoutes.moodSpacePath,
          name: AppRoutes.moodSpaceName,
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) =>
              MoodSpaceScreen(onBack: () => _goBackOrToday(context)),
        ),
        GoRoute(
          path: AppRoutes.settingsPath,
          name: AppRoutes.settingsName,
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) =>
              SettingsScreen(onBack: () => _goBackOrToday(context)),
        ),
      ],
    );
  }
}
