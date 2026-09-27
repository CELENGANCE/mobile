import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'Screens/login_screen.dart';

void main() {
  runApp(const ProviderScope(child: CelenganceApp()));
}

class CelenganceApp extends StatelessWidget {
  const CelenganceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Celengance',
      theme: ThemeData(
        colorScheme:
            ColorScheme.fromSeed(
              seedColor: const Color(0xFF0D3214),
              brightness: Brightness.light,
            ).copyWith(
              primary: const Color(0xFF0A280F),
              secondary: const Color(0xFFF75D80),
              error: const Color(0xFFD95B74),
              surface: Colors.white,
            ),
        scaffoldBackgroundColor: const Color(0xFFF6F8F6),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}
