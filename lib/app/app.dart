import 'package:material_ui/material_ui.dart';

class DudeApp extends StatelessWidget {
  const DudeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dude – Your Smart Personal Assistant',
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.indigo)),
      home: const Scaffold(body: Center(child: Text('Dude'))),
    );
  }
}
