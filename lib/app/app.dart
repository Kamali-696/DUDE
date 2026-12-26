import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import 'router/app_router.dart';

class DudeApp extends StatefulWidget {
  const DudeApp({super.key, this.router});

  /// Optional router override for tests or custom initial routes.
  final GoRouter? router;

  @override
  State<DudeApp> createState() => _DudeAppState();
}

class _DudeAppState extends State<DudeApp> {
  late final GoRouter _router = widget.router ?? AppRouter.createRouter();

  @override
  void dispose() {
    if (widget.router == null) {
      _router.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Dude – Your Smart Personal Assistant',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      routerConfig: _router,
    );
  }
}
