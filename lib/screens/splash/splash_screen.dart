import 'dart:async';
import 'dart:math' as math;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../theme/repixel_theme.dart';
import '../../widgets/repixel_brand_widgets.dart';
import '../auth/login_screen.dart';
import '../auth/verify_email_screen.dart';
import '../dashboard/dashboard_shell.dart';
import '../onboarding/onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _borderController;

  @override
  void initState() {
    super.initState();
    _borderController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    _bootstrapAndRoute();
  }

  Future<void> _bootstrapAndRoute() async {
    final minTimer = Future<void>.delayed(const Duration(seconds: 3));
    final prefsFuture = SharedPreferences.getInstance();
    final authUserFuture = FirebaseAuth.instance.authStateChanges().first;

    final results = await Future.wait<dynamic>([
      minTimer,
      prefsFuture,
      authUserFuture,
    ]);

    if (!mounted) return;

    final prefs = results[1] as SharedPreferences;
    final user = results[2] as User?;
    final seenOnboarding = prefs.getBool('seen_onboarding') ?? false;

    Widget nextScreen;
    if (user != null) {
      await user.reload();
      final refreshed = FirebaseAuth.instance.currentUser;
      nextScreen = (refreshed?.emailVerified ?? false)
          ? const DashboardShell()
          : const VerifyEmailScreen();
    } else if (!seenOnboarding) {
      nextScreen = const OnboardingScreen();
    } else {
      nextScreen = const LoginScreen();
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => nextScreen),
    );
  }

  @override
  void dispose() {
    _borderController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: RePixelTheme.lightSplashGradient),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _borderController,
                builder: (_, child) {
                  return Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: SweepGradient(
                        transform: GradientRotation(
                          _borderController.value * 2 * math.pi,
                        ),
                        colors: const [
                          RePixelTheme.deepOliveTaupe,
                          RePixelTheme.goldenTaupe,
                          RePixelTheme.offWhite,
                          RePixelTheme.darkTaupe,
                        ],
                      ),
                    ),
                    child: child,
                  );
                },
                child: const RePixelLogoBadge(size: 112, showBorder: false),
              ),
              const SizedBox(height: 24),
              const Text(
                'RePixel',
                style: TextStyle(
                  color: RePixelTheme.charcoalBackground,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Pure clarity, pixel by pixel',
                style: TextStyle(
                  color: RePixelTheme.deepOliveTaupe,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 36),
              const SizedBox(
                width: 30,
                height: 30,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: RePixelTheme.deepOliveTaupe,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}