import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/ielts_profile.dart';
import '../models/user_profile_details.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_theme_provider.dart';
import '../services/ielts_service.dart';
import '../services/profile_service.dart';
import '../utils/avatar_helper.dart';
import '../utils/constants.dart';
import '../utils/ielts_scoring.dart';
import '../utils/theme.dart';
import '../utils/ui_helpers.dart';
import '../widgets/app_card.dart';
import '../widgets/gradient_button.dart';
import '../widgets/user_avatar.dart';
import 'interview_setup_screen.dart';

const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
String _date(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// Profile tab: picture (with change / remove), personal details, account, the Job and
/// IELTS summaries, settings, log out.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _uploading = false;
  Future<IeltsProfile?>? _ielts;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    if (auth.hasIelts && auth.uid.isNotEmpty) {
      _ielts = IeltsService().getProfile(auth.uid).timeout(const Duration(seconds: 10));
    }
  }

  // ------------------------------------------------------------------ photo
  void _photoMenu(bool hasPhoto) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose a picture'),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto();
              },
            ),
            if (hasPhoto)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: AppColors.danger),
                title: const Text('Remove picture'),
                onTap: () {
                  Navigator.pop(ctx);
                  _removePhoto();
                },
              ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickPhoto() async {
    final auth = context.read<AuthProvider>();
    try {
      final res = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
      if (res == null || res.files.isEmpty) return;
      final file = res.files.first;
      final bytes = file.bytes;
      if (bytes == null) {
        if (mounted) showAppSnack(context, 'Could not read that picture.', error: true);
        return;
      }
      setState(() => _uploading = true);
      final ext = (file.extension ?? 'jpg').toLowerCase();

      // 1) Firebase Storage (needs the Blaze plan on new projects).
      String? err = 'skip';
      if (ProfileService.isSupported(ext) && bytes.length <= ProfileService.maxBytes) {
        err = await auth.uploadProfilePhoto(bytes, ext);
      }
      // 2) Free-plan fallback: save a small copy inside the user document.
      if (err != null) {
        try {
          final dataUrl = await makeInlineAvatar(bytes);
          await auth.db.updateUser(auth.uid, {'photoUrl': dataUrl});
          await auth.refreshUser();
          err = null;
        } catch (e) {
          err = e.toString().replaceFirst('Exception: ', '');
        }
      }
      if (!mounted) return;
      showAppSnack(context, err ?? 'Profile picture updated.', error: err != null);
    } catch (_) {
      if (mounted) showAppSnack(context, 'Could not change the picture.', error: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _removePhoto() async {
    setState(() => _uploading = true);
    final err = await context.read<AuthProvider>().removeProfilePhoto();
    if (!mounted) return;
    setState(() => _uploading = false);
    showAppSnack(context, err ?? 'Picture removed.', error: err != null);
  }

  // ---------------------------------------------------------------- details
  void _editDetails() {
    final auth = context.read<AuthProvider>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _EditDetailsSheet(
        name: auth.userModel?.name ?? '',
        details: auth.details,
        onSave: (name, d) => auth.saveProfileDetails(name: name, newDetails: d),
      ),
    );
  }

  Future<void> _confirm({
    required String title,
    required String message,
    required String yes,
    required Future<void> Function() onYes,
    bool danger = false,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(yes, style: TextStyle(color: danger ? AppColors.danger : null)),
          ),
        ],
      ),
    );
    if (ok == true) await onYes();
  }

  Future<void> _upgrade() async {
    final auth = context.read<AuthProvider>();
    final adding = auth.hasIelts ? 'Job Interview' : 'IELTS';
    await _confirm(
      title: 'Add $adding?',
      message: 'Your account will have both Job Interview and IELTS. This cannot be undone.',
      yes: 'Add $adding',
      onYes: () async {
        final err = await auth.upgradeToBoth();
        if (mounted) {
          showAppSnack(context, err ?? '$adding added to your account.', error: err != null);
        }
      },
    );
  }

  Future<void> _openUrl(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) showAppSnack(context, 'Could not open the link.', error: true);
    }
  }

  // ------------------------------------------------------------------ build
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final lt = context.watch<LocaleThemeProvider>();
    final user = auth.userModel;
    final name = user?.name ?? '';
    final email = auth.firebaseUser?.email ?? user?.email ?? '';
    final photo = user?.photoUrl ?? '';
    final d = auth.details;

    final totalFields = UserProfileDetails.total + 2;
    final filled = d.filled + (name.trim().isNotEmpty ? 1 : 0) + (photo.isNotEmpty ? 1 : 0);
    final percent = filled / totalFields;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            _header(name, email, photo),
            const SizedBox(height: 14),
            _completeness(percent, d, photo.isNotEmpty),
            const SizedBox(height: 14),
            _detailsCard(d),
            const SizedBox(height: 14),
            _accountCard(auth),
            if (auth.hasJob && auth.profile != null) ...[
              const SizedBox(height: 14),
              _jobCard(auth),
            ],
            if (auth.hasIelts) ...[
              const SizedBox(height: 14),
              _ieltsCard(),
            ],
            const SizedBox(height: 14),
            _settingsCard(auth, lt),
            const SizedBox(height: 14),
            _legalAndExit(auth),
          ],
        ),
      ),
    );
  }

  Widget _header(String name, String email, String photo) {
    final user = context.read<AuthProvider>().userModel;
    final typeLabel = user == null
        ? ''
        : (user.isBoth ? 'Job + IELTS' : (user.isIelts ? 'IELTS' : 'Job Interview'));
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 20),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: UserAvatar(photoUrl: photo, name: name, radius: 52),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Material(
                  color: AppColors.orange,
                  shape: const CircleBorder(side: BorderSide(color: Colors.white, width: 2)),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _uploading ? null : () => _photoMenu(photo.isNotEmpty),
                    child: Padding(
                      padding: const EdgeInsets.all(9),
                      child: _uploading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.camera_alt, size: 18, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(name.isEmpty ? 'Your name' : name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          if (email.isNotEmpty)
            Text(email, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              if (typeLabel.isNotEmpty) _chip(Icons.school, typeLabel),
              _chip(Icons.workspace_premium,
                  (user?.plan ?? 'free') == 'free' ? 'Free plan' : 'Premium'),
              _chip(Icons.bolt, '${user?.credits ?? 0} credits'),
            ],
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white54),
              minimumSize: const Size(0, 40),
            ),
            onPressed: _uploading ? null : () => _photoMenu(photo.isNotEmpty),
            icon: const Icon(Icons.add_a_photo_outlined, size: 18),
            label: Text(photo.isEmpty ? 'Add a picture' : 'Change picture'),
          ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.o(0.18),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Colors.white),
            const SizedBox(width: 5),
            Text(text, style: const TextStyle(color: Colors.white, fontSize: 12)),
          ],
        ),
      );

  Widget _completeness(double percent, UserProfileDetails d, bool hasPhoto) {
    final pct = (percent * 100).round();
    String? next;
    if (!hasPhoto) {
      next = 'Add a profile picture';
    } else if (d.phone.isEmpty) {
      next = 'Add your phone number';
    } else if (d.city.isEmpty) {
      next = 'Add your city';
    } else if (d.education.isEmpty) {
      next = 'Add your education';
    } else if (d.experience.isEmpty) {
      next = 'Add your experience level';
    } else if (d.careerGoals.isEmpty) {
      next = 'Add your career goals';
    } else if (d.skills.isEmpty) {
      next = 'Add your skills';
    }
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Profile completeness', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              Text('$pct%',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: pct == 100 ? AppColors.success : context.accent)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: percent.clamp(0.0, 1.0).toDouble(),
              minHeight: 10,
              backgroundColor: context.appBorder,
              color: pct == 100 ? AppColors.success : AppColors.secondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            next == null ? 'Great! Your profile is complete.' : 'Next: $next',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, String value, {Widget? trailing}) {
    final empty = value.trim().isEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.hint),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 1),
                Text(
                  empty ? 'Not added' : value,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: empty ? AppColors.hint : context.headingColor,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _cardTitle(String title, {Widget? action}) => Row(
        children: [
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
          if (action != null) action,
        ],
      );

  Widget _detailsCard(UserProfileDetails d) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(
            'Personal details',
            action: TextButton.icon(
              onPressed: _editDetails,
              icon: const Icon(Icons.edit, size: 16),
              label: const Text('Edit'),
            ),
          ),
          _row(Icons.phone_outlined, 'Phone', d.phone),
          _row(Icons.location_on_outlined, 'City', d.city),
          _row(Icons.school_outlined, 'Education', d.education),
          _row(Icons.work_outline, 'Experience', d.experience),
          _row(Icons.flag_outlined, 'Career goals', d.careerGoals),
          _row(Icons.psychology_outlined, 'Skills', d.skills.join(', ')),
        ],
      ),
    );
  }

  Widget _accountCard(AuthProvider auth) {
    final user = auth.userModel;
    final verified = (auth.firebaseUser?.emailVerified ?? false) || (user?.emailVerified ?? false);
    final usesPassword =
        auth.firebaseUser?.providerData.any((p) => p.providerId == 'password') ?? false;
    final code = user?.referralCode ?? '';
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle('Account'),
          _row(
            Icons.email_outlined,
            'Email',
            auth.firebaseUser?.email ?? user?.email ?? '',
            trailing: usesPassword
                ? Icon(verified ? Icons.verified : Icons.error_outline,
                    color: verified ? AppColors.success : AppColors.warning, size: 20)
                : const Icon(Icons.verified, color: AppColors.success, size: 20),
          ),
          _row(Icons.calendar_today_outlined, 'Member since',
              user?.createdAt == null ? '' : _date(user!.createdAt!)),
          if (code.isNotEmpty)
            _row(
              Icons.card_giftcard,
              'Your referral code',
              code,
              trailing: IconButton(
                icon: const Icon(Icons.copy, size: 18),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: code));
                  if (mounted) showAppSnack(context, 'Referral code copied.');
                },
              ),
            ),
          if (user != null && !user.isBoth) ...[
            const SizedBox(height: 6),
            OutlinedButton.icon(
              onPressed: _upgrade,
              icon: const Icon(Icons.add_circle_outline),
              label: Text(user.hasIelts ? 'Also prepare for Job Interviews' : 'Also prepare for IELTS'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _jobCard(AuthProvider auth) {
    final p = auth.profile!;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(
            'Job interview',
            action: TextButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const InterviewSetupScreen(editing: true))),
              icon: const Icon(Icons.edit, size: 16),
              label: const Text('Edit'),
            ),
          ),
          _row(Icons.badge_outlined, 'Job', p.jobCategory),
          _row(Icons.business_outlined, 'Company', p.company),
          _row(Icons.event_outlined, 'Interview date',
              '${_date(p.interviewDate)}  (${p.daysLeft >= 0 ? '${p.daysLeft} days left' : 'passed'})'),
          _row(Icons.record_voice_over_outlined, 'Interview type', p.interviewType),
          _row(Icons.translate, 'English level', p.englishLevel),
        ],
      ),
    );
  }

  Widget _ieltsCard() {
    return AppCard(
      child: FutureBuilder<IeltsProfile?>(
        future: _ielts,
        builder: (context, snap) {
          final p = snap.data;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _cardTitle('IELTS goal'),
              if (snap.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: LinearProgressIndicator(),
                )
              else if (p == null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text('Not set yet. Open the IELTS tab and tap "Set my goal".',
                      style: Theme.of(context).textTheme.bodySmall),
                )
              else ...[
                _row(Icons.assignment_outlined, 'Test type',
                    p.isAcademic ? 'Academic' : 'General Training'),
                _row(Icons.flag_outlined, 'Target band',
                    p.targetBand == 0 ? '' : bandText(p.targetBand)),
                _row(Icons.trending_up, 'Current level', p.currentLevel),
                _row(Icons.event_outlined, 'Exam date',
                    p.examDate == null ? '' : _date(p.examDate!)),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _settingsCard(AuthProvider auth, LocaleThemeProvider lt) {
    final dark = lt.themeMode == ThemeMode.dark ||
        (lt.themeMode == ThemeMode.system && context.isDark);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle('Settings'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Dark mode'),
            secondary: const Icon(Icons.dark_mode_outlined),
            value: dark,
            onChanged: (v) => lt.setDark(v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Practice reminders'),
            secondary: const Icon(Icons.notifications_active_outlined),
            value: auth.userModel?.notificationsOn ?? true,
            onChanged: (v) => auth.setNotifications(v),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.language, color: AppColors.hint),
              const SizedBox(width: 12),
              const Expanded(child: Text('Language')),
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'en', label: Text('English')),
                  ButtonSegment(value: 'ur', label: Text('اردو')),
                ],
                selected: {lt.locale.languageCode == 'ur' ? 'ur' : 'en'},
                onSelectionChanged: (s) {
                  final code = s.first;
                  lt.setLanguage(code);
                  auth.saveLanguage(code);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legalAndExit(AuthProvider auth) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(
                onPressed: () => _openUrl(AppConstants.termsUrl),
                child: const Text('Terms of use')),
            TextButton(
                onPressed: () => _openUrl(AppConstants.privacyUrl),
                child: const Text('Privacy policy')),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
            onPressed: () => _confirm(
              title: 'Log out?',
              message: 'You will need to sign in again next time.',
              yes: 'Log out',
              onYes: () => auth.signOut(),
            ),
          ),
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: () => _confirm(
            title: 'Delete account?',
            message:
                'Your account and saved data will be permanently deleted. This cannot be undone.',
            yes: 'Delete',
            danger: true,
            onYes: () async {
              final err = await auth.deleteAccount();
              if (err != null && mounted) showAppSnack(context, err, error: true);
            },
          ),
          child: const Text('Delete my account', style: TextStyle(color: AppColors.danger)),
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------- Edit sheet
class _EditDetailsSheet extends StatefulWidget {
  final String name;
  final UserProfileDetails details;
  final Future<String?> Function(String name, UserProfileDetails details) onSave;

  const _EditDetailsSheet({
    required this.name,
    required this.details,
    required this.onSave,
  });

  @override
  State<_EditDetailsSheet> createState() => _EditDetailsSheetState();
}

class _EditDetailsSheetState extends State<_EditDetailsSheet> {
  late final TextEditingController _name = TextEditingController(text: widget.name);
  late final TextEditingController _phone = TextEditingController(text: widget.details.phone);
  late final TextEditingController _city = TextEditingController(text: widget.details.city);
  late final TextEditingController _goals =
      TextEditingController(text: widget.details.careerGoals);
  late final TextEditingController _skills =
      TextEditingController(text: widget.details.skills.join(', '));
  late String _education = widget.details.education;
  late String _experience = widget.details.experience;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _phone, _city, _goals, _skills]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      showAppSnack(context, 'Please enter your name.', error: true);
      return;
    }
    setState(() => _saving = true);
    final skills = _skills.text
        .split(RegExp(r'[,\n]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final err = await widget.onSave(
      _name.text,
      UserProfileDetails(
        phone: _phone.text.trim(),
        city: _city.text.trim(),
        education: _education,
        experience: _experience,
        careerGoals: _goals.text.trim(),
        skills: skills,
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (err == null) {
      Navigator.of(context).pop();
    } else {
      showAppSnack(context, err, error: true);
    }
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w600)),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Edit profile', style: Theme.of(context).textTheme.titleLarge),
            _label('Full name'),
            TextField(controller: _name, textCapitalization: TextCapitalization.words),
            _label('Phone (optional)'),
            TextField(controller: _phone, keyboardType: TextInputType.phone),
            _label('City (optional)'),
            TextField(controller: _city, textCapitalization: TextCapitalization.words),
            _label('Education'),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final e in AppConstants.educationLevels)
                  ChoiceChip(
                    label: Text(e),
                    selected: _education == e,
                    onSelected: (s) => setState(() => _education = s ? e : ''),
                  ),
              ],
            ),
            _label('Experience'),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final e in AppConstants.experienceLevels)
                  ChoiceChip(
                    label: Text(e),
                    selected: _experience == e,
                    onSelected: (s) => setState(() => _experience = s ? e : ''),
                  ),
              ],
            ),
            _label('Career goals'),
            TextField(
              controller: _goals,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(hintText: 'What job or score do you want?'),
            ),
            _label('Skills (separate with commas)'),
            TextField(
              controller: _skills,
              minLines: 1,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'Excel, customer service, English'),
            ),
            const SizedBox(height: 20),
            GradientButton(label: 'Save', loading: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
