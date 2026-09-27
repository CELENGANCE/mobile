import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/landing_screen.dart';

import 'providers/transaction_provider.dart';

void main() {
  runApp(const CelenganceApp());
}

class CelenganceApp extends StatelessWidget {
  const CelenganceApp({super.key});

  @override
  Widget build(BuildContext context) {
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
    );
  }
}
