import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'screens/splash/splash_screen.dart';
import 'theme/repixel_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const RePixelApp());
}

class RePixelApp extends StatelessWidget {
  const RePixelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RePixel',
      debugShowCheckedModeBanner: false,
      theme: RePixelTheme.lightTheme,
      darkTheme: RePixelTheme.lightTheme,
      themeMode: ThemeMode.system,
      home: const SplashScreen(),
    );
  }
}