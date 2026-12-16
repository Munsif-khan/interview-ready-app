import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'l10n/app_strings.dart';
import 'providers/auth_provider.dart';
import 'providers/interview_provider.dart';
import 'providers/locale_theme_provider.dart';
import 'screens/auth_gate.dart';
import 'services/ads_service.dart';
import 'services/ai_service.dart';
import 'services/auth_service.dart';
import 'services/billing_service.dart';
import 'services/firestore_service.dart';
import 'services/notification_service.dart';
import 'utils/constants.dart';
import 'utils/theme.dart';

/// Entry point. Run with:  flutter run
///
/// Firebase is configured with the native files you download from the Firebase
/// console (android/app/google-services.json and ios/Runner/GoogleService-Info.plist),
/// so no API keys are written in Dart code.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    runApp(_FatalErrorApp(message: 'Firebase could not start.\n$e'));
    return;
  }

  // Stay logged in (like Facebook): on web the session is kept in the browser's
  // storage (IndexedDB) until the user taps Log out. Android keeps it by default.
  if (kIsWeb) {
    try {
      await FirebaseAuth.instance.setPersistence(Persistence.LOCAL);
    } catch (e) {
      debugPrint('Login persistence not set: $e');
    }
  }

  // App Check only runs on phones. Web and desktop need their own provider setup,
  // and activating it there caused the ArgumentError. Failure must never stop the app.
  final isPhone = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  // App Check on WEB needs a reCAPTCHA v3 site key (free). Pass it when you run:
  //   --dart-define=RECAPTCHA_SITE_KEY=your_key
  // Without the key web skips App Check (activating it with no web provider is what
  // caused "ArgumentError is not a subtype of JavaScriptObject"). If App Check is set to
  // ENFORCED in the Firebase console, web requests are rejected until a key is given.
  const webKey = String.fromEnvironment('RECAPTCHA_SITE_KEY');
  if (kIsWeb) {
    if (webKey.isNotEmpty) {
      try {
        await FirebaseAppCheck.instance.activate(webProvider: ReCaptchaV3Provider(webKey));
      } catch (e) {
        debugPrint('Web App Check not active: $e');
      }
    } else {
      debugPrint('Web App Check skipped: no RECAPTCHA_SITE_KEY given.');
    }
  }

  if (isPhone) {
    try {
      await FirebaseAppCheck.instance.activate(
        androidProvider: kReleaseMode ? AndroidProvider.playIntegrity : AndroidProvider.debug,
        appleProvider: kReleaseMode ? AppleProvider.appAttest : AppleProvider.debug,
      );
    } catch (e) {
      debugPrint('App Check not active: $e');
    }
  }

  if (isPhone) {
    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    } catch (_) {}
  }

  final themeProvider = await LocaleThemeProvider.load();

  // Google Mobile Ads exists only on Android and iOS.
  final ads = AdsService();
  if (isPhone) {
    try {
      await ads.init().timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LocaleThemeProvider>.value(value: themeProvider),
        Provider<AuthService>(create: (_) => AuthService()),
        Provider<FirestoreService>(create: (_) => FirestoreService()),
        Provider<AiService>(create: (_) => AiService()),
        ChangeNotifierProvider<AuthProvider>(
          create: (c) => AuthProvider(c.read<AuthService>(), c.read<FirestoreService>()),
        ),
        ChangeNotifierProvider<AdsService>.value(value: ads),
        ChangeNotifierProvider<BillingService>(
          create: (c) => BillingService(c.read<AuthProvider>())..init(),
        ),
        ChangeNotifierProvider<InterviewProvider>(
          create: (c) => InterviewProvider(c.read<AiService>(), c.read<FirestoreService>()),
        ),
      ],
      child: const InterviewReadyApp(),
    ),
  );
}

class InterviewReadyApp extends StatelessWidget {
  const InterviewReadyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final lt = context.watch<LocaleThemeProvider>();
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(urdu: lt.isUrdu),
      darkTheme: AppTheme.dark(urdu: lt.isUrdu),
      themeMode: lt.themeMode,
      locale: lt.locale,
      supportedLocales: AppStrings.supportedLocales,
      localizationsDelegates: const [
        AppStrings.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Urdu uses a right-to-left layout automatically through the locale.
      home: const AuthGate(),
    );
  }
}

/// Shown only if Firebase cannot start (for example a missing google-services.json).
class _FatalErrorApp extends StatelessWidget {
  final String message;
  const _FatalErrorApp({required this.message});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 56, color: AppColors.danger),
                  const SizedBox(height: 16),
                  const Text('Setup is not finished',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                    '$message\n\nAdd google-services.json (Android) and GoogleService-Info.plist (iOS) from your Firebase console, then run the app again.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
