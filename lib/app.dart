import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'screens/auth/login_page.dart';
import 'screens/auth/pin_setup_page.dart';
import 'screens/auth/signup_page.dart';
import 'screens/dashboard/dashboard_page.dart';
import 'screens/landing/landing_page.dart';

class EduNexaApp extends StatelessWidget {
  const EduNexaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ThemeNotifier(),
      child: Consumer<ThemeNotifier>(
        builder: (context, themeNotifier, _) {
          return MaterialApp(
            title: 'ASHTHVINAYAK INTERNATIONAL SCHOOL',
            debugShowCheckedModeBanner: false,
            theme: AppThemes.light,
            darkTheme: AppThemes.dark,
            themeMode: themeNotifier.mode,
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
        },
      ),
    );
  }
}
