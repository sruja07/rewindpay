import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/gradient_button.dart';
import '../widgets/hero_illustration.dart';
import '../widgets/rewindpay_logo.dart';

/// RewindPay Welcome / Get Started screen.
///
/// Premium fintech security aesthetic:
///   - Brand mark (shield + rewind + payment identity)
///   - Tagline: "Pause the pressure. Protect the payment."
///   - Hero illustration: smartphone + protective shield + rewind symbol
///   - Product description
///   - Primary "Get Started" button
///   - Security reassurance footer
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  late final AnimationController _fadeController;
  late final AnimationController _floatController;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _floatAnimation;

  @override
  void initState() {
    super.initState();

    // Fade-in when the screen loads (runs once).
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );

    // Slight floating animation for the hero illustration (loops).
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
    _floatAnimation = CurvedAnimation(
      parent: _floatController,
      curve: Curves.easeInOut,
    );

    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isCompact = size.width < 600;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isCompact ? 24 : 40,
              ).copyWith(top: 20, bottom: 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 16),

                  // Branding
                  const RewindPayLogo(size: 64),
                  const SizedBox(height: 16),
                  const Text(
                    'RewindPay',
                    style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w800,
                      fontSize: 34,
                      letterSpacing: -0.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),

                  // Tagline
                  const Text(
                    'Pause the pressure.\nProtect the payment.',
                    style: TextStyle(
                      color: AppColors.primaryViolet,
                      fontWeight: FontWeight.w700,
                      fontSize: 20,
                      height: 1.35,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),

                  // Hero illustration (focal point)
                  HeroIllustration(
                    animation: _floatAnimation,
                    width: isCompact ? 260 : 320,
                  ),
                  const SizedBox(height: 40),

                  // Description
                  const Text(
                    'Smart protection that helps you recognize '
                    'suspicious payments before it\'s too late.',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontWeight: FontWeight.w400,
                      fontSize: 15,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 36),

                  // Primary button
                  GradientPrimaryButton(
                    label: 'Get Started →',
                    icon: const Icon(Icons.arrow_forward,
                        size: 18, color: Colors.white),
                    onPressed: () {
                      Navigator.of(context).pushNamed('/get-started');
                    },
                  ),
                  const SizedBox(height: 32),

                  // Security reassurance
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 4,
                    children: [
                      const Icon(
                        Icons.shield,
                        size: 18,
                        color: AppColors.deepPurple,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'AI-powered payment safety',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
