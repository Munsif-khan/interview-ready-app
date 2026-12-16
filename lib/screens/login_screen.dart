import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_strings.dart';
import '../providers/auth_provider.dart';
import '../utils/constants.dart';
import '../utils/theme.dart';
import '../utils/ui_helpers.dart';
import '../utils/validators.dart';
import '../widgets/app_card.dart';
import '../widgets/app_logo.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/gradient_button.dart';

/// Login / sign up: Google and Email + password only (phone login was removed).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _signup = false;
  bool _busy = false;
  bool _hidePassword = true;

  final _emailForm = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _referral = TextEditingController();

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _referral]) {
      c.dispose();
    }
    super.dispose();
  }

  AuthProvider get _auth => context.read<AuthProvider>();

  /// Returns false and shows an error when the referral code is invalid.
  bool _referralOk() {
    if (!_signup) return true; // no referral field on the login page
    final err = Validators.referral(_referral.text);
    if (err != null) {
      showAppSnack(context, err, error: true);
      return false;
    }
    return true;
  }

  String? get _refValue => (!_signup || _referral.text.trim().isEmpty)
      ? null
      : _referral.text.trim().toUpperCase();

  // ---------------- Google ----------------
  Future<void> _google() async {
    if (_busy) return; // never start a second popup while one is open
    if (!_referralOk()) return;
    setState(() => _busy = true);
    final err = await _auth.signInWithGoogle(referral: _refValue);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) showAppSnack(context, err, error: true);
  }

  // ---------------- Email ----------------
  Future<void> _emailSubmit() async {
    if (_busy) return;
    if (!(_emailForm.currentState?.validate() ?? false)) return;
    if (_signup && !_referralOk()) return;
    setState(() => _busy = true);
    final String? err = _signup
        ? await _auth.signUpWithEmail(
            name: _name.text.trim(),
            email: _email.text,
            password: _password.text,
            referral: _refValue,
          )
        : await _auth.signInWithEmail(email: _email.text, password: _password.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) showAppSnack(context, err, error: true);
  }

  Future<void> _forgot() async {
    final ctrl = TextEditingController(text: _email.text);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset password'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(hintText: 'Your email address'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.tr('Cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Send link')),
        ],
      ),
    );
    final email = ctrl.text;
    // Not disposed here on purpose: the dialog is still animating out, and disposing
    // a controller its TextField still uses throws "used after being disposed".
    if (ok != true || !mounted) return;
    final bad = Validators.email(email);
    if (bad != null) {
      showAppSnack(context, bad, error: true);
      return;
    }
    final err = await _auth.sendPasswordReset(email);
    if (!mounted) return;
    showAppSnack(context, err ?? 'Reset link sent. Please check your email.', error: err != null);
  }

  // ---------------- UI ----------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: FadeSlideIn(
                child: Column(
                  children: [
                    const AppLogoWidget(size: 72, showWordmark: true),
                    const SizedBox(height: 20),
                    AppCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(_signup ? 'Create your account' : context.tr('Welcome Back'),
                              style: Theme.of(context).textTheme.headlineSmall),
                          const SizedBox(height: 4),
                          Text(
                              _signup
                                  ? 'Sign up with Google or your email'
                                  : 'Login to continue your interview journey',
                              style: Theme.of(context).textTheme.bodyMedium),
                          const SizedBox(height: 18),
                          _googleButton(),
                          const SizedBox(height: 14),
                          _orDivider(),
                          const SizedBox(height: 14),
                          _emailSection(),
                        ],
                      ),
                    ),
                    // The referral code is only for new accounts: hidden on the login page.
                    if (_signup) ...[
                      const SizedBox(height: 14),
                      _referralField(),
                    ],
                    const SizedBox(height: 18),
                    _footer(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _googleButton() {
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        onPressed: _busy ? null : _google,
        style: OutlinedButton.styleFrom(
          backgroundColor: context.isDark ? AppColors.darkCard : Colors.white,
          foregroundColor: context.headingColor,
          side: BorderSide(color: context.isDark ? AppColors.darkBorder : const Color(0xFFCBD5E1)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: const Text('G',
                  style: TextStyle(
                      color: Color(0xFF4285F4), fontWeight: FontWeight.w800, fontSize: 17)),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(_signup ? 'Sign up with Google' : 'Continue with Google',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _orDivider() => Row(
        children: [
          const Expanded(child: Divider()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text('or', style: Theme.of(context).textTheme.bodySmall),
          ),
          const Expanded(child: Divider()),
        ],
      );

  // ----- Email -----
  Widget _emailSection() {
    return Form(
      key: _emailForm,
      child: Column(
        key: const ValueKey('email'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_signup) ...[
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              validator: Validators.fullName,
              decoration: InputDecoration(
                hintText: 'Full name',
                prefixIcon: Icon(Icons.person, color: context.accent),
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            validator: Validators.email,
            decoration: InputDecoration(
              hintText: 'Email address',
              prefixIcon: Icon(Icons.email, color: context.accent),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _password,
            obscureText: _hidePassword,
            validator: Validators.password,
            decoration: InputDecoration(
              hintText: 'Password',
              prefixIcon: Icon(Icons.lock, color: context.accent),
              suffixIcon: IconButton(
                icon: Icon(_hidePassword ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => _hidePassword = !_hidePassword),
              ),
            ),
          ),
          if (!_signup)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(onPressed: _forgot, child: const Text('Forgot password?')),
            )
          else
            const SizedBox(height: 8),
          GradientButton(
            label: _signup ? 'Create Account' : context.tr('Login'),
            loading: _busy,
            onPressed: _emailSubmit,
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: () => setState(() => _signup = !_signup),
            child: Text(_signup ? 'I already have an account' : 'Create account'),
          ),
        ],
      ),
    );
  }

  Widget _referralField() {
    return TextFormField(
      controller: _referral,
      textCapitalization: TextCapitalization.characters,
      maxLength: 6,
      decoration: InputDecoration(
        counterText: '',
        hintText: 'Referral code (optional)',
        prefixIcon: Icon(Icons.card_giftcard, color: AppColors.orange),
      ),
    );
  }

  Widget _footer() {
    final style = Theme.of(context).textTheme.bodySmall;
    Widget link(String text, String url) => GestureDetector(
          onTap: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
          child: Text(text,
              style: style?.copyWith(color: context.accent, fontWeight: FontWeight.w600)),
        );
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        Text('By continuing you agree to', style: style),
        link('Terms', AppConstants.termsUrl),
        Text('&', style: style),
        link('Privacy', AppConstants.privacyUrl),
      ],
    );
  }
}
