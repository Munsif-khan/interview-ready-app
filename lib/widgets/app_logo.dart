import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../utils/constants.dart';

/// Vector version of the logo: "Mic + Check in a Speech Bubble".
/// [withBackground] = true draws the rounded-square app icon (radius 22%).
/// [withBackground] = false draws only the white bubble (for gradient backgrounds).
class LogoSymbol extends StatelessWidget {
  final double size;
  final bool withBackground;

  const LogoSymbol({super.key, this.size = 96, this.withBackground = true});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _LogoPainter(withBackground)),
    );
  }
}

class _LogoPainter extends CustomPainter {
  final bool withBackground;
  _LogoPainter(this.withBackground);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width, size.height); // draw in a 1 x 1 unit square
    const unit = Rect.fromLTWH(0, 0, 1, 1);
    final shader = AppColors.primaryGradient.createShader(unit);

    if (withBackground) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(unit, const Radius.circular(0.22)),
        Paint()..shader = shader,
      );
    }

    // Speech bubble with a small tail at the bottom-left.
    final bubble = Path()
      ..addRRect(RRect.fromLTRBR(0.16, 0.20, 0.84, 0.66, const Radius.circular(0.14)));
    final tail = Path()
      ..moveTo(0.24, 0.62)
      ..lineTo(0.19, 0.82)
      ..lineTo(0.42, 0.64)
      ..close();
    canvas.drawPath(
      Path.combine(PathOperation.union, bubble, tail),
      Paint()..color = Colors.white,
    );

    // Microphone in the gradient color.
    canvas.drawRRect(
      RRect.fromLTRBR(0.445, 0.28, 0.555, 0.49, const Radius.circular(0.055)),
      Paint()..shader = shader,
    );
    final line = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.024
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(const Rect.fromLTRB(0.40, 0.35, 0.60, 0.55), 0, math.pi, false, line);
    canvas.drawLine(const Offset(0.5, 0.55), const Offset(0.5, 0.59), line);
    canvas.drawLine(const Offset(0.455, 0.59), const Offset(0.545, 0.59), line);

    // Orange check badge on the top-right of the bubble.
    const badge = Offset(0.80, 0.21);
    canvas.drawCircle(badge, 0.125, Paint()..color = Colors.white);
    canvas.drawCircle(badge, 0.105, Paint()..color = AppColors.orange);
    final check = Path()
      ..moveTo(0.755, 0.21)
      ..lineTo(0.787, 0.242)
      ..lineTo(0.847, 0.178);
    canvas.drawPath(
      check,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.026
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LogoPainter old) => old.withBackground != withBackground;
}

/// Logo used on splash, onboarding and login.
/// Draws the vector logo directly. The PNG files in assets/logo/ do not exist yet,
/// and asking for them caused the "Missing assets/logo/...png" errors on web.
/// (Generate them once with: flutter test test/generate_logo_test.dart)
class AppLogoWidget extends StatelessWidget {
  final double size;
  final bool showWordmark;
  final bool showTagline;

  /// true when shown on the blue-violet gradient (white symbol and white text).
  final bool onDark;

  const AppLogoWidget({
    super.key,
    this.size = 96,
    this.showWordmark = false,
    this.showTagline = false,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final symbol = LogoSymbol(size: size, withBackground: !onDark);

    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;
    final interviewColor = onDark || isDarkTheme ? Colors.white : AppColors.primary;
    final readyColor = onDark || isDarkTheme ? Colors.white : AppColors.secondary;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        symbol,
        if (showWordmark) ...[
          SizedBox(height: size * 0.18),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: 'Interview ', style: TextStyle(color: interviewColor)),
                TextSpan(text: 'Ready', style: TextStyle(color: readyColor)),
              ],
            ),
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: size * 0.30 < 22 ? 22 : size * 0.30,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
        if (showTagline) ...[
          const SizedBox(height: 4),
          Text(
            AppConstants.tagline,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: onDark ? Colors.white.o(0.85) : AppColors.hint,
            ),
          ),
        ],
      ],
    );
  }
}
