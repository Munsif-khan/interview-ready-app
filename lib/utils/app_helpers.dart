import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'constants.dart';

/// Quick internet check (used before AI calls to show a friendly offline message).
Future<bool> hasInternet() async {
  // dart:io lookups do not exist in the browser. The Cloud Function call itself
  // reports a network problem there, so never block Chrome here.
  if (kIsWeb) return true;
  try {
    final r = await InternetAddress.lookup('google.com')
        .timeout(const Duration(seconds: 4));
    return r.isNotEmpty && r.first.rawAddress.isNotEmpty;
  } catch (_) {
    return false;
  }
}

const String offlineMessage =
    'You are offline. Please connect to the internet to use AI features.';

/// Icon + color for each practice mode (Text = blue, Voice = violet, Real = orange, IELTS = green).
class ModeStyle {
  final IconData icon;
  final Color color;
  final String label;
  const ModeStyle(this.icon, this.color, this.label);

  static ModeStyle of(String mode) {
    switch (mode) {
      case 'voice':
        return const ModeStyle(Icons.mic, AppColors.secondary, 'Voice');
      case 'real':
        return const ModeStyle(Icons.chat_bubble, AppColors.orange, 'Real Conversation');
      case 'ielts':
        return const ModeStyle(Icons.school, AppColors.success, 'IELTS');
      default:
        return const ModeStyle(Icons.keyboard, Color(0xFF2563EB), 'Text');
    }
  }
}

/// White icon inside a colored circle (design system rule for icons).
class CircleIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const CircleIcon({super.key, required this.icon, required this.color, this.size = 46});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Icon(icon, color: Colors.white, size: size * 0.52),
    );
  }
}

/// Color of a 0-10 score: green = good, amber = medium, red = low.
Color scoreColor(double score10) {
  if (score10 >= 7) return AppColors.success;
  if (score10 >= 5) return AppColors.warning;
  return AppColors.danger;
}
