import 'package:flutter/material.dart';

import 'screens/goal_input_screen.dart';

void main() {
  runApp(const CelenganceApp());
}

class CelenganceApp extends StatelessWidget {
  const CelenganceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Celengance',

      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        useMaterial3: true,

        fontFamily: 'Inter',

        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),

        scaffoldBackgroundColor: const Color(0xffF8F9FB),

        appBarTheme: const AppBarTheme(
          elevation: 0,

          backgroundColor: Colors.transparent,

          foregroundColor: Colors.black,
        ),

        cardTheme: CardThemeData(
          elevation: 0,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),

      home: const GoalInputScreen(),
    );
  }
}
