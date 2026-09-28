import 'package:flutter/material.dart';
<<<<<<< HEAD
import 'package:provider/provider.dart';

import 'screens/landing_screen.dart';

import 'providers/transaction_provider.dart';
=======
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'Screens/login_screen.dart';
>>>>>>> main-amril

void main() {
  runApp(const ProviderScope(child: CelenganceApp()));
}

class CelenganceApp extends StatelessWidget {
  const CelenganceApp({super.key});

  @override
  Widget build(BuildContext context) {
<<<<<<< HEAD
    return ChangeNotifierProvider(
      create: (_) => TransactionProvider(),

      child: MaterialApp(
        title: 'Celengance',

        debugShowCheckedModeBanner: false,

        theme: ThemeData(
          useMaterial3: true,

          fontFamily: 'Inter',

          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff063B1E)),

          scaffoldBackgroundColor: const Color(0xffF7FAF7),

          appBarTheme: const AppBarTheme(
            elevation: 0,

            backgroundColor: Colors.transparent,

            foregroundColor: Colors.black,
          ),

          cardTheme: CardThemeData(
            elevation: 0,

            color: Colors.white,

            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),

          inputDecorationTheme: InputDecorationTheme(
            filled: true,

            fillColor: Colors.white,

            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),

              borderSide: BorderSide.none,
            ),
          ),

          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xff063B1E),

              foregroundColor: Colors.white,

              padding: const EdgeInsets.symmetric(vertical: 16),

              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),

        home: const LandingScreen(),
      ),
=======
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
>>>>>>> main-amril
    );
  }
}
