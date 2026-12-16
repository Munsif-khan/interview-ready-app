import 'package:flutter/material.dart';

import '../utils/constants.dart';
import '../utils/theme.dart';

/// Standard card: radius 16, padding 16, soft shadow (light) or border (dark).
/// [leftAccent] draws a colored bar on the left (used for Mistakes / Better Answer cards).
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final double borderWidth;
  final Color? leftAccent;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.onTap,
    this.color,
    this.borderColor,
    this.borderWidth = 1,
    this.leftAccent,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    final dark = context.isDark;

    Widget inner = Padding(padding: padding, child: child);
    if (leftAccent != null) {
      inner = IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: leftAccent),
            Expanded(child: Padding(padding: padding, child: child)),
          ],
        ),
      );
    }

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color ?? context.appCard,
        borderRadius: radius,
        border: Border.all(
          color: borderColor ?? (dark ? AppColors.darkBorder : Colors.transparent),
          width: borderWidth,
        ),
        boxShadow: dark
            ? null
            : [
                BoxShadow(
                  color: AppColors.headingLight.o(0.06),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Material(
          color: Colors.transparent,
          child: onTap == null ? inner : InkWell(onTap: onTap, child: inner),
        ),
      ),
    );
  }
}
