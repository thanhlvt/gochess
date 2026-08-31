import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ui/screens/home_screen.dart';
import 'ui/theme/board_theme.dart';

void main() {
  runApp(const ProviderScope(child: GoChessApp()));
}

class GoChessApp extends StatelessWidget {
  const GoChessApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cờ Vây',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.brown),
        useMaterial3: true,
        extensions: const [BoardTheme.light],
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.brown,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        extensions: const [BoardTheme.dark],
      ),
      home: const HomeScreen(),
    );
  }
}
