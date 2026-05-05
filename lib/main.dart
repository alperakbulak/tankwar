import 'package:flutter/material.dart';

import 'game/game_screen.dart';

void main() {
  runApp(const TankWarApp());
}

class TankWarApp extends StatelessWidget {
  const TankWarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TankWar',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF000000),
        useMaterial3: true,
      ),
      home: const GameScreen(),
    );
  }
}
