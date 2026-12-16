// Generates the three logo PNG files from the vector logo (LogoSymbol).
//
// Run once from the project root:
//   flutter test test/generate_logo_test.dart
//
// It writes:
//   assets/logo/app_icon.png      1024x1024  full gradient square + logo (app icon)
//   assets/logo/foreground.png    1024x1024  transparent, logo inside the Android safe zone
//   assets/logo/symbol_white.png  1024x1024  transparent, white bubble logo (splash/onboarding/login)
//
// Then run:
//   dart run flutter_launcher_icons
//   dart run flutter_native_splash:create
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interview_ready/utils/constants.dart';
import 'package:interview_ready/widgets/app_logo.dart';

/// Draws [child] in a 512x512 box and saves it as a 1024x1024 PNG (pixel ratio 2).
Future<void> _export(
  WidgetTester tester, {
  required Widget child,
  required String path,
}) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: RepaintBoundary(
          key: key,
          child: SizedBox(width: 512, height: 512, child: child),
        ),
      ),
    ),
  );

  await tester.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final ui.Image image = await boundary.toImage(pixelRatio: 2);
    final ByteData? data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('generate logo PNG files', (tester) async {
    tester.view.physicalSize = const Size(1024, 1024);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // 1) App icon: full-bleed gradient square (the OS applies its own rounded mask).
    //    The logo sits inside the 70% safe area.
    await _export(
      tester,
      path: 'assets/logo/app_icon.png',
      child: Container(
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        alignment: Alignment.center,
        child: const LogoSymbol(size: 512 * 0.70, withBackground: false),
      ),
    );

    // 2) Adaptive icon foreground: transparent, inside the 66% Android safe zone.
    await _export(
      tester,
      path: 'assets/logo/foreground.png',
      child: const Center(child: LogoSymbol(size: 512 * 0.62, withBackground: false)),
    );

    // 3) White symbol for gradient backgrounds (splash, onboarding, login header).
    await _export(
      tester,
      path: 'assets/logo/symbol_white.png',
      child: const Center(child: LogoSymbol(size: 512 * 0.80, withBackground: false)),
    );

    expect(File('assets/logo/app_icon.png').existsSync(), isTrue);
    expect(File('assets/logo/foreground.png').existsSync(), isTrue);
    expect(File('assets/logo/symbol_white.png').existsSync(), isTrue);
  });
}
