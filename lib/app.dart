import 'package:flutter/material.dart';
import 'package:flutter_reference/features/example/presentation/screens/example_list_screen.dart';

import 'core/theme/app_theme.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'App',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: const ExampleListScreen(),
    );
  }
}
