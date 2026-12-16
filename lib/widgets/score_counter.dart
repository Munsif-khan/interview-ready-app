import 'package:flutter/material.dart';

import '../utils/text_utils.dart';

/// Number that counts up from 0 to [value] (animated score counter).
class AnimatedScoreText extends StatelessWidget {
  final double value;
  final TextStyle? style;
  final String suffix;
  final int decimals;
  final Duration duration;

  const AnimatedScoreText({
    super.key,
    required this.value,
    this.style,
    this.suffix = '',
    this.decimals = 1,
    this.duration = const Duration(milliseconds: 1400),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(
        '${decimals == 0 ? v.round().toString() : v.toStringAsFixed(decimals)}$suffix',
        style: style,
      ),
    );
  }
}

/// Five stars filled by a 0-10 score (each star = 2 points).
class StarRow extends StatelessWidget {
  final double score10;
  final double size;
  const StarRow({super.key, required this.score10, this.size = 26});

  @override
  Widget build(BuildContext context) {
    final stars = score10 / 2;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final IconData icon = stars >= i + 1
            ? Icons.star
            : (stars >= i + 0.5 ? Icons.star_half : Icons.star_border);
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 300 + i * 140),
          builder: (context, v, child) => Opacity(
            opacity: v,
            child: Transform.scale(scale: 0.6 + 0.4 * v, child: child),
          ),
          child: Icon(icon, color: const Color(0xFFFBBF24), size: size),
        );
      }),
    );
  }
}

/// "7.5" or "7" without trailing zeros.
String shortScore(double v) => scoreText(v);
