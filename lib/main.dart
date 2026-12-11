import 'widgets/connectivity_wrapper.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as provider;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'Screens/splash_screen.dart';
import 'Screens/goal_input_screen.dart';
import 'providers/transaction_provider.dart';
import 'services/notification_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  NotificationService.instance.initialize();
  runApp(const ProviderScope(child: CelenganceApp()));
}

class CelenganceApp extends StatelessWidget {
  const CelenganceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return provider.ChangeNotifierProvider(
      create: (_) => TransactionProvider(),
      child: MaterialApp(
        title: 'Celengance',
        debugShowCheckedModeBanner: false,
        builder: (context, child) {
          return ConnectivityWrapper(child: child ?? const SizedBox.shrink());
        },

        theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'Inter',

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
              backgroundColor: const Color(0xFF0A280F),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),

        home: const SplashScreen(),
        routes: {'/goal-input': (_) => const GoalInputScreen()},
      ),
    );
  }
}
