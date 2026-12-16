import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../utils/constants.dart';

/// Full-screen blue-violet gradient with 2 soft blurred white circles
/// (220 and 160 px, 8% opacity). Used on Splash and Onboarding.
class GradientBackground extends StatelessWidget {
  final Widget child;
  const GradientBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
      child: Stack(
        children: [
          Positioned(top: -70, right: -60, child: _blurCircle(220)),
          Positioned(bottom: -50, left: -50, child: _blurCircle(160)),
          Positioned.fill(child: child),
        ],
      ),
    );
  }

  Widget _blurCircle(double size) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: Colors.white.o(0.08), shape: BoxShape.circle),
      ),
    );
  }
}
