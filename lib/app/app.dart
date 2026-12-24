import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/design_preview/design_preview_screen.dart';

class DudeApp extends StatelessWidget {
  const DudeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dude – Your Smart Personal Assistant',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: const DesignPreviewScreen(),
    );
  }
}
