import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../theme/repixel_theme.dart';
import '../../widgets/repixel_brand_widgets.dart';
import '../dashboard/dashboard_shell.dart';
import 'login_screen.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool _checking = false;
  bool _resending = false;

  Future<void> _resend() async {
    setState(() => _resending = true);
    try {
      await AuthService.sendEmailVerification();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Verification email resent.')),
      );
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  Future<void> _checkVerified() async {
    setState(() => _checking = true);
    try {
      final verified = await AuthService.refreshAndCheckVerified();
      if (!mounted) return;
      if (verified) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const DashboardShell()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Email not verified yet. Check your inbox and retry.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = AuthService.currentUser?.email ?? '';

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: RePixelTheme.midDarkAuthGradient),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const RePixelBrandRow(),
                    const SizedBox(height: 22),
                    Card(
                      color: RePixelTheme.lightTintCard,
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Verify Your Email',
                              style: TextStyle(
                                color: RePixelTheme.charcoalBackground,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'We sent a verification link to $email.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: RePixelTheme.deepOliveTaupe,
                              ),
                            ),
                            const SizedBox(height: 20),
                            ElevatedButton(
                              onPressed: _checking ? null : _checkVerified,
                              child: const Text("I've Verified"),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton(
                              onPressed: _resending ? null : _resend,
                              child: const Text('Resend Email'),
                            ),
                            TextButton(
                              onPressed: () async {
                                await AuthService.signOut();
                                if (!context.mounted) return;
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                    builder: (_) => const LoginScreen(),
                                  ),
                                );
                              },
                              child: const Text('Sign Out'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}