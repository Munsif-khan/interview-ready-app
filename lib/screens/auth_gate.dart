import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/locale_theme_provider.dart';
import '../widgets/state_views.dart';
import 'account_type_screen.dart';
import 'email_verify_screen.dart';
import 'ielts_shell.dart';
import 'interview_setup_screen.dart';
import 'login_screen.dart';
import 'main_shell.dart';
import 'onboarding_screen.dart';
import 'splash_screen.dart';

/// Decides which screen to show:
/// Splash (1.5 s) -> Onboarding (first time) -> Login ->
///   (new email accounts) Verify email -> (new accounts) Job / IELTS choice ->
///   Job account:   My Interview Setup -> Main app
///   IELTS account: IELTS app (no job interview setup).
/// A returning user with a valid Firebase session skips Login and lands on the
/// dashboard directly; an expired or revoked session returns to Login.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _splashDone = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _splashDone = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lt = context.watch<LocaleThemeProvider>();
    final auth = context.watch<AuthProvider>();

    Widget page;
    if (!_splashDone || auth.status == AuthStatus.initializing) {
      page = const SplashScreen();
    } else if (!lt.onboardingSeen) {
      page = OnboardingScreen(onFinished: () => lt.markOnboardingSeen());
    } else {
      switch (auth.status) {
        case AuthStatus.unauthenticated:
          page = const LoginScreen();
          break;
        case AuthStatus.loadingData:
          page = const Scaffold(body: LoadingView(message: 'Loading your account...'));
          break;
        case AuthStatus.error:
          page = Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: ErrorView(
                      message: auth.errorMessage ?? 'Could not load your account.',
                      onRetry: auth.retry,
                    ),
                  ),
                  TextButton(
                    onPressed: auth.signOut,
                    child: const Text('Log out'),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          );
          break;
        case AuthStatus.ready:
          if (auth.needsEmailVerification) {
            page = const EmailVerifyScreen();
          } else if (auth.userModel?.accountTypeSet == false) {
            // Only brand-new accounts. Existing accounts default to accountTypeSet = true.
            page = const AccountTypeScreen();
          } else if (auth.isIelts) {
            page = const IeltsShell();
          } else {
            page = auth.profile == null ? const InterviewSetupScreen() : const MainShell();
          }
          break;
        case AuthStatus.initializing:
          page = const SplashScreen();
          break;
      }
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: KeyedSubtree(key: ValueKey(page.runtimeType), child: page),
    );
  }
}
