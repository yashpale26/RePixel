import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../theme/repixel_theme.dart';
import '../auth/login_screen.dart';
import '../auth/register_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  static const List<_SlideData> _slides = [
    _SlideData(
      icon: Icons.deblur_rounded,
      title: 'Image Denoising',
      description:
      'Convert noisy, grainy photographs into cleaner reconstructions by '
          'removing Gaussian, salt-and-pepper, and speckle artifacts.',
    ),
    _SlideData(
      icon: Icons.hub_rounded,
      title: 'Denoising Autoencoders',
      description:
      'Process images through a Convolutional Denoising Autoencoder (DCAE) '
          'that compresses visual structure and reconstructs clean pixels.',
    ),
    _SlideData(
      icon: Icons.analytics_rounded,
      title: 'Quality Comparison',
      description:
      'Compare original, noisy, and reconstructed images side-by-side '
          'with MSE, PSNR, and SSIM metrics whenever a reference exists.',
    ),
  ];

  Future<void> _finishTo(Widget destination) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seen_onboarding', true);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => destination),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _currentIndex == _slides.length - 1;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: RePixelTheme.primaryFullGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => _finishTo(const LoginScreen()),
                    child: const Text(
                      'Skip',
                      style: TextStyle(
                        color: RePixelTheme.charcoalBackground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _slides.length,
                    onPageChanged: (idx) => setState(() => _currentIndex = idx),
                    itemBuilder: (_, index) {
                      final slide = _slides[index];
                      return Center(
                        child: Card(
                          color: RePixelTheme.lightTintCard,
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircleAvatar(
                                  radius: 44,
                                  backgroundColor:
                                  RePixelTheme.goldenTaupe.withValues(alpha: 0.25),
                                  child: Icon(
                                    slide.icon,
                                    size: 44,
                                    color: RePixelTheme.deepOliveTaupe,
                                  ),
                                ),
                                const SizedBox(height: 24),
                                Text(
                                  slide.title,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: RePixelTheme.charcoalBackground,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  slide.description,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: RePixelTheme.deepOliveTaupe,
                                    fontSize: 15,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_slides.length, (i) {
                    final active = i == _currentIndex;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: active ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: active
                            ? RePixelTheme.deepOliveTaupe
                            : RePixelTheme.darkTaupe.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    if (_currentIndex > 0)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            _pageController.previousPage(
                              duration: const Duration(milliseconds: 280),
                              curve: Curves.easeOut,
                            );
                          },
                          child: const Text('Previous'),
                        ),
                      ),
                    if (_currentIndex > 0) const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          if (!isLast) {
                            _pageController.nextPage(
                              duration: const Duration(milliseconds: 280),
                              curve: Curves.easeOut,
                            );
                          } else {
                            _finishTo(const LoginScreen());
                          }
                        },
                        child: Text(isLast ? 'Get Started' : 'Next'),
                      ),
                    ),
                  ],
                ),
                if (isLast) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => _finishTo(const RegisterScreen()),
                    child: const Text(
                      'New to RePixel? Create an account',
                      style: TextStyle(color: RePixelTheme.charcoalBackground),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SlideData {
  final IconData icon;
  final String title;
  final String description;
  const _SlideData({
    required this.icon,
    required this.title,
    required this.description,
  });
}