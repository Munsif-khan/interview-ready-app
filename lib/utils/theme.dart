import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'constants.dart';

/// Fade + slide-up page transition (300 ms) used for every route.
class FadeSlideTransitionsBuilder extends PageTransitionsBuilder {
  const FadeSlideTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
            .animate(curved),
        child: child,
      ),
    );
  }
}

class AppTheme {
  AppTheme._();

  static ThemeData light({bool urdu = false}) => _build(Brightness.light, urdu);
  static ThemeData dark({bool urdu = false}) => _build(Brightness.dark, urdu);

  static ThemeData _build(Brightness brightness, bool urdu) {
    final dark = brightness == Brightness.dark;
    final base = ThemeData(brightness: brightness, useMaterial3: true);

    final heading = dark ? Colors.white : AppColors.headingLight;
    final sub = dark ? AppColors.subDark : AppColors.subLight;
    final body = dark ? AppColors.bodyDark : AppColors.bodyLight;
    final bg = dark ? AppColors.darkBg : AppColors.lightBg;
    final card = dark ? AppColors.darkCard : AppColors.lightCard;
    final border = dark ? AppColors.darkBorder : AppColors.lightBorder;
    final accent = dark ? AppColors.primaryOnDark : AppColors.primary;

    // Poppins for English, Noto Naskh Arabic for Urdu (Poppins has no Urdu glyphs).
    final TextTheme fontTheme = urdu
        ? GoogleFonts.notoNaskhArabicTextTheme(base.textTheme)
        : GoogleFonts.poppinsTextTheme(base.textTheme);
    final colored = fontTheme.apply(bodyColor: body, displayColor: heading);

    final textTheme = colored.copyWith(
      headlineMedium: colored.headlineMedium
          ?.copyWith(fontWeight: FontWeight.bold, fontSize: 26, color: heading),
      headlineSmall: colored.headlineSmall
          ?.copyWith(fontWeight: FontWeight.bold, fontSize: 22, color: heading),
      titleLarge: colored.titleLarge
          ?.copyWith(fontWeight: FontWeight.w600, fontSize: 18, color: sub),
      titleMedium: colored.titleMedium
          ?.copyWith(fontWeight: FontWeight.w600, fontSize: 16, color: sub),
      bodyLarge: colored.bodyLarge?.copyWith(fontSize: 16, color: body),
      bodyMedium: colored.bodyMedium?.copyWith(fontSize: 14, color: body),
      bodySmall: colored.bodySmall
          ?.copyWith(fontSize: 12.5, color: AppColors.hint),
      labelLarge: colored.labelLarge
          ?.copyWith(fontWeight: FontWeight.bold, fontSize: 16),
    );

    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
    ).copyWith(
      primary: accent,
      secondary: AppColors.secondary,
      error: AppColors.danger,
      surface: card,
    );

    OutlineInputBorder inputBorder(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c, width: w),
        );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      dividerColor: border,
      dividerTheme: DividerThemeData(color: border, thickness: 1),
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final p in TargetPlatform.values)
            p: const FadeSlideTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: heading),
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: heading,
          fontWeight: FontWeight.bold,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        hintStyle: const TextStyle(color: AppColors.hint, fontSize: 14),
        helperStyle: const TextStyle(color: AppColors.hint, fontSize: 12),
        border: inputBorder(border),
        enabledBorder: inputBorder(border),
        focusedBorder: inputBorder(accent, 1.6),
        errorBorder: inputBorder(AppColors.danger),
        focusedErrorBorder: inputBorder(AppColors.danger, 1.6),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          foregroundColor: accent,
          side: BorderSide(color: border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        showCheckmark: false,
        backgroundColor: card,
        selectedColor: AppColors.primary,
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: dark ? AppColors.darkCard : Colors.white,
        selectedItemColor: dark ? AppColors.primaryOnDark : AppColors.primary,
        unselectedItemColor: AppColors.hint,
        type: BottomNavigationBarType.fixed,
        showUnselectedLabels: true,
      ),
    );
  }
}

/// Quick access to themed colors from any widget: `context.appCard`.
extension ThemeColorsX on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get appBg => isDark ? AppColors.darkBg : AppColors.lightBg;
  Color get appCard => isDark ? AppColors.darkCard : AppColors.lightCard;
  Color get appBorder => isDark ? AppColors.darkBorder : AppColors.lightBorder;
  Color get headingColor => isDark ? Colors.white : AppColors.headingLight;
  Color get subColor => isDark ? AppColors.subDark : AppColors.subLight;
  Color get bodyTextColor => isDark ? AppColors.bodyDark : AppColors.bodyLight;
  Color get hintTextColor => AppColors.hint;
  Color get blueHighlight => isDark ? AppColors.darkBlueHi : AppColors.lightBlueHi;
  Color get violetHighlight => isDark ? AppColors.darkVioletHi : AppColors.lightVioletHi;
  Color get orangeHighlight => isDark ? AppColors.darkOrangeHi : AppColors.lightOrangeHi;
  Color get accent => isDark ? AppColors.primaryOnDark : AppColors.primary;
}
