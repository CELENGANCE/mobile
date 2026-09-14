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
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const GoalInputScreen(),
    );
  }
}