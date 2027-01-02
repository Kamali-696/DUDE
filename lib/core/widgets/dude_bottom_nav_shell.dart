import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_accents.dart';

/// Persistent app shell hosting Dude's five Material 3 bottom destinations
/// inside a floating dock; the active tab lights up in its own colour.
///
/// Wraps GoRouter's [StatefulNavigationShell] so each tab keeps its own
/// scroll position and internal state when switching destinations.
class DudeBottomNavShell extends StatelessWidget {
  const DudeBottomNavShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      // Re-tapping the active tab returns to that tab's initial location.
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  static const _tabAccents = [
    DudeAccents.sun,
    DudeAccents.blue,
    DudeAccents.pink,
    DudeAccents.green,
    DudeAccents.violet,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final block = _tabAccents[navigationShell.currentIndex].block(context);
    final isNarrow = MediaQuery.sizeOf(context).width < 380;
    final labelColor = theme.colorScheme.onSurface;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: navigationShell,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          child: Material(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(30),
            clipBehavior: Clip.antiAlias,
            elevation: isDark ? 0 : 6,
            shadowColor: const Color(0x401C1A36),
            child: NavigationBarTheme(
              data: NavigationBarThemeData(
                backgroundColor: theme.colorScheme.surface,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                indicatorColor: block.color,
                iconTheme: WidgetStateProperty.resolveWith(
                  (states) => IconThemeData(
                    size: 23,
                    color: states.contains(WidgetState.selected)
                        ? block.ink
                        : labelColor.withValues(alpha: 0.72),
                  ),
                ),
                labelTextStyle: WidgetStateProperty.resolveWith((states) {
                  final selected = states.contains(WidgetState.selected);
                  return theme.textTheme.labelSmall?.copyWith(
                    letterSpacing: 0,
                    // Bold "Attendance" would wrap on narrow phones.
                    fontWeight: selected && !isNarrow
                        ? FontWeight.w800
                        : FontWeight.w600,
                    color: labelColor.withValues(alpha: selected ? 1 : 0.72),
                  );
                }),
              ),
              child: MediaQuery.withClampedTextScaling(
                // Five labels share the width; let them grow only when they fit.
                maxScaleFactor: isNarrow ? 1 : 1.15,
                child: NavigationBar(
                  height: 70,
                  selectedIndex: navigationShell.currentIndex,
                  onDestinationSelected: _onDestinationSelected,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.wb_sunny_outlined),
                      selectedIcon: Icon(Icons.wb_sunny_rounded),
                      label: 'Today',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.calendar_today_outlined),
                      selectedIcon: Icon(Icons.calendar_today_rounded),
                      label: 'Schedule',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.check_circle_outline_rounded),
                      selectedIcon: Icon(Icons.check_circle_rounded),
                      label: 'Tasks',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.fact_check_outlined),
                      selectedIcon: Icon(Icons.fact_check_rounded),
                      label: 'Attendance',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.grid_view_outlined),
                      selectedIcon: Icon(Icons.grid_view_rounded),
                      label: 'More',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
