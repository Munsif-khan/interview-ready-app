import 'package:flutter/material.dart';

import '../widgets/app_logo.dart';
import '../widgets/gradient_background.dart';

/// Logo + wordmark on the gradient. Fade + scale-in (600 ms).
/// AuthGate keeps this screen visible for 1.5 s in total.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 600))
        ..forward();
  late final Animation<double> _curve = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: Center(
          child: FadeTransition(
            opacity: _curve,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.8, end: 1).animate(_curve),
              child: const AppLogoWidget(
                size: 110,
                showWordmark: true,
                showTagline: true,
                onDark: true,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
