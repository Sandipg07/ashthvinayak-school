import 'package:flutter/material.dart';

import 'screens/auth/login_page.dart';
import 'screens/auth/pin_setup_page.dart';
import 'screens/auth/signup_page.dart';
import 'screens/dashboard/dashboard_page.dart';
import 'screens/landing/landing_page.dart';

class EduNexaApp extends StatelessWidget {
  const EduNexaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ASHTHVINAYAK INTERNATIONAL SCHOOL',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1976D2)),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        fontFamily: 'Inter',
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => LandingPage(
              onSignIn: () => Navigator.pushNamed(context, '/login'),
              onSignUp: () => Navigator.pushNamed(context, '/signup'),
              onViewDemo: () => Navigator.pushNamed(context, '/dashboard'),
            ),
        '/login': (_) => const LoginPage(),
        '/signup': (_) => const SignUpPage(),
        '/pin-setup': (_) => const PinSetupPage(),
        '/dashboard': (_) => const DashboardPage(),
      },
    );
  }
}
