import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/firebase_config.dart';
import 'services/auth_service.dart';
import 'services/edunexa_api.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final firebaseOptions = FirebaseConfig.current;
  if (firebaseOptions != null) {
    await Firebase.initializeApp(options: firebaseOptions);
  } else {
    debugPrint(
      'Firebase is not configured. Ashthvinayak International School is running in UI preview mode; authentication is disabled.',
    );
  }
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        Provider(create: (_) => EduNexaApi(), dispose: (_, api) => api.close()),
      ],
      child: const EduNexaApp(),
    ),
  );
}
