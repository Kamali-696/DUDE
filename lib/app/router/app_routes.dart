/// Centralized route paths and route names for Dude.
///
/// Keeping paths and names in one place prevents typos and avoids hardcoding
/// route strings across screens and widgets.
abstract final class AppRoutes {
  // Bottom navigation destinations (5 main branches)
  static const String todayPath = '/today';
  static const String todayName = 'today';

  static const String schedulePath = '/schedule';
  static const String scheduleName = 'schedule';

  static const String subjectsPath = '/subjects';
  static const String subjectsName = 'subjects';

  static const String attendancePath = '/attendance';
  static const String attendanceName = 'attendance';

  static const String tasksPath = '/tasks';
  static const String tasksName = 'tasks';

  static const String morePath = '/more';
  static const String moreName = 'more';

  // Secondary destinations opened from More (or Today shortcut)
  static const String notesPath = '/notes';
  static const String notesName = 'notes';

  static const String ideaVaultPath = '/idea-vault';
  static const String ideaVaultName = 'ideaVault';

  static const String moodSpacePath = '/mood-space';
  static const String moodSpaceName = 'moodSpace';

  static const String settingsPath = '/settings';
  static const String settingsName = 'settings';
}
