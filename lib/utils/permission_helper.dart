import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../l10n/app_strings.dart';
import 'constants.dart';

/// Shows a friendly explanation BEFORE the system permission pop-up.
class PermissionHelper {
  PermissionHelper._();

  /// permission_handler is used on phones only.
  static bool get _isPhone =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Microphone (+ speech recognition on iOS). Returns true when allowed.
  static Future<bool> ensureMicrophone(BuildContext context) async {
    // Web and desktop: speech recognition asks by itself when it starts.
    if (!_isPhone) return true;
    final needed = <Permission>[
      Permission.microphone,
      if (defaultTargetPlatform == TargetPlatform.iOS) Permission.speech,
    ];
    return _ensure(
      context,
      permissions: needed,
      icon: Icons.mic,
      color: AppColors.secondary,
      title: 'Allow microphone',
      message:
          'Interview Ready uses your microphone only while you practise speaking, so the app can turn your voice into text and check your answers. We do not save your voice recordings.',
      deniedMessage:
          'Microphone is blocked. Please open Settings and allow the microphone to use voice practice.',
    );
  }

  /// Notification permission (needed on Android 13+ and iOS).
  static Future<bool> ensureNotifications(BuildContext context) async {
    if (!_isPhone) return false;
    return _ensure(
      context,
      permissions: [Permission.notification],
      icon: Icons.notifications_active,
      color: AppColors.orange,
      title: 'Allow reminders',
      message:
          'We can remind you to practise every day and before your interview. You can turn this off at any time in Settings.',
      deniedMessage:
          'Notifications are blocked. Open Settings if you want to get practice reminders.',
    );
  }

  static Future<bool> _ensure(
    BuildContext context, {
    required List<Permission> permissions,
    required IconData icon,
    required Color color,
    required String title,
    required String message,
    required String deniedMessage,
  }) async {
    bool allGranted = true;
    bool anyPermanent = false;
    for (final p in permissions) {
      final s = await p.status;
      if (!s.isGranted) allGranted = false;
      if (s.isPermanentlyDenied) anyPermanent = true;
    }
    if (allGranted) return true;
    if (!context.mounted) return false;

    if (anyPermanent) {
      final open = await _dialog(context,
          icon: icon,
          color: color,
          title: title,
          message: deniedMessage,
          yes: 'Open Settings');
      if (open == true) await openAppSettings();
      return false;
    }

    final ok = await _dialog(context,
        icon: icon, color: color, title: title, message: message, yes: context.tr('Allow'));
    if (ok != true) return false;

    bool granted = true;
    for (final p in permissions) {
      final r = await p.request();
      if (!r.isGranted) granted = false;
    }
    if (!granted && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(deniedMessage),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    return granted;
  }

  static Future<bool?> _dialog(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String message,
    required String yes,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: Icon(icon, color: Colors.white, size: 36),
            ),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center,
                style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(message,
                textAlign: TextAlign.center, style: Theme.of(ctx).textTheme.bodyMedium),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.tr('Not now'))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                minimumSize: const Size(110, 44), backgroundColor: color),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(yes),
          ),
        ],
      ),
    );
  }
}
