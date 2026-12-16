import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../utils/ui_helpers.dart';
import '../widgets/app_card.dart';
import '../widgets/gradient_button.dart';

/// Shown after Email sign-up: the user opens the verification link that Firebase
/// emailed (free, no Cloud Functions) and then taps "I have verified".
class EmailVerifyScreen extends StatefulWidget {
  const EmailVerifyScreen({super.key});

  @override
  State<EmailVerifyScreen> createState() => _EmailVerifyScreenState();
}

class _EmailVerifyScreenState extends State<EmailVerifyScreen> {
  static const int _cooldownSeconds = 60;

  bool _busy = false;
  int _resendLeft = _cooldownSeconds; // the sign-up already sent the first email
  Timer? _timer;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _startCooldown();
    // Check quietly every 5 seconds, so the user moves on as soon as the link is opened.
    _poll = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || _busy) return;
      context.read<AuthProvider>().checkEmailVerified();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _poll?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _resendLeft = _cooldownSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_resendLeft <= 1) t.cancel();
      setState(() => _resendLeft = _resendLeft <= 1 ? 0 : _resendLeft - 1);
    });
  }

  Future<void> _resend() async {
    final failed = context.read<AuthProvider>().verificationError != null;
    if (_busy || (_resendLeft > 0 && !failed)) return;
    setState(() => _busy = true);
    final err = await context.read<AuthProvider>().resendVerificationEmail();
    if (!mounted) return;
    setState(() => _busy = false);
    _startCooldown(); // wait again, also after an error (no repeated tries)
    showAppSnack(context, err ?? 'Email sent. Please check your inbox (and Spam).',
        error: err != null);
  }

  Future<void> _check() async {
    if (_busy) return;
    setState(() => _busy = true);
    final err = await context.read<AuthProvider>().checkEmailVerified();
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) showAppSnack(context, err, error: true);
    // On success AuthGate moves on automatically.
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    // If the first email could not be sent, resending is allowed straight away.
    final sendFailed = auth.verificationError != null;
    final canResend = !_busy && (_resendLeft == 0 || sendFailed);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AppCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Verify your email',
                        style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 6),
                    Text(
                      sendFailed
                          ? 'We could not send the verification email to '
                              '${auth.firebaseUser?.email ?? 'your email'}. '
                              'Tap "Resend email" below.'
                          : 'We sent a verification link to '
                              '${auth.firebaseUser?.email ?? 'your email'}. '
                              'Open the link (check Spam / Junk too), then come back. '
                              'This page continues by itself once it is verified.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    if (sendFailed) ...[
                      const SizedBox(height: 8),
                      Text(auth.verificationError!,
                          style: const TextStyle(color: Colors.red, fontSize: 13)),
                    ],
                    const SizedBox(height: 16),
                    GradientButton(
                        label: 'I have verified my email', loading: _busy, onPressed: _check),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: _busy ? null : auth.signOut,
                          child: const Text('Use another account'),
                        ),
                        TextButton(
                          onPressed: canResend ? _resend : null,
                          child: Text((_resendLeft > 0 && !sendFailed)
                              ? 'Resend in ${_resendLeft}s'
                              : 'Resend email'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
