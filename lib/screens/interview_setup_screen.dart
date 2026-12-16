import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/interview_profile.dart';
import '../providers/auth_provider.dart';
import '../utils/app_helpers.dart';
import '../utils/constants.dart';
import '../utils/text_utils.dart';
import '../utils/theme.dart';
import '../utils/ui_helpers.dart';
import '../utils/validators.dart';
import '../widgets/app_card.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/gradient_button.dart';

/// "My Interview" - everything in the app is personalised from this screen.
/// [editing] = true when opened from Profile (shows a back button).
class InterviewSetupScreen extends StatefulWidget {
  final bool editing;
  const InterviewSetupScreen({super.key, this.editing = false});

  @override
  State<InterviewSetupScreen> createState() => _InterviewSetupScreenState();
}

class _InterviewSetupScreenState extends State<InterviewSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _company = TextEditingController();

  String? _education;
  String? _job;
  DateTime? _date;
  TimeOfDay? _time;
  String _type = 'Both';
  String _level = 'Intermediate';
  bool _submitted = false;
  bool _saving = false;
  String _jobQuery = '';

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    final p = auth.profile;
    if (p != null) {
      _name.text = p.name;
      _age.text = p.age > 0 ? '${p.age}' : '';
      _company.text = p.company;
      _education = AppConstants.educationLevels.contains(p.education) ? p.education : null;
      _job = p.jobCategory;
      _date = p.interviewDate.isBefore(DateTime.now()) ? null : p.interviewDate;
      _time = TimeOfDay(hour: p.hour, minute: p.minute);
      _type = p.interviewType;
      _level = p.englishLevel;
    } else {
      _name.text = auth.userModel?.name ?? '';
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _company.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date ?? now.add(const Duration(days: 3)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 10, minute: 0),
    );
    if (t != null) setState(() => _time = t);
  }

  Future<void> _showAllJobs() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.appBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _AllJobsSheet(),
    );
    if (picked != null) setState(() => _job = picked);
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final formOk = _formKey.currentState?.validate() ?? false;
    if (!formOk || _job == null || _education == null || _date == null || _time == null) {
      showAppSnack(context, 'Please fill all the fields.', error: true);
      return;
    }
    final hh = _time!.hour.toString().padLeft(2, '0');
    final mm = _time!.minute.toString().padLeft(2, '0');
    final profile = InterviewProfile(
      name: _name.text.trim(),
      age: int.parse(_age.text.trim()),
      education: _education!,
      jobCategory: _job!,
      company: _company.text.trim(),
      interviewDate: DateTime(_date!.year, _date!.month, _date!.day),
      interviewTime: '$hh:$mm',
      interviewType: _type,
      englishLevel: _level,
    );
    setState(() => _saving = true);
    final nav = Navigator.of(context, rootNavigator: true);
    final message =
        'Practice will be based on ${profile.jobCategory} - ${profile.company}';
    final err = await context.read<AuthProvider>().saveInterviewProfile(profile);
    if (err != null) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnack(context, err, error: true);
      return;
    }
    // Show "saved" for 2 seconds. On first setup the Home screen replaces this
    // screen at once, so the dialog is opened on the root navigator.
    showDialog<void>(
      context: nav.context,
      barrierDismissible: false,
      builder: (_) => _SavedDialog(message: message),
    );
    await Future<void>.delayed(const Duration(seconds: 2));
    if (nav.canPop()) nav.pop();
    if (mounted) {
      setState(() => _saving = false);
      if (widget.editing && Navigator.of(context).canPop()) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: widget.editing,
        title: Text(context.tr('My Interview')),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
          children: [
            Text('Tell us about your interview, AI will ask only related questions',
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 14),
            FadeSlideIn(child: _personalCard()),
            const SizedBox(height: 14),
            FadeSlideIn(delay: const Duration(milliseconds: 80), child: _jobCard()),
            const SizedBox(height: 14),
            FadeSlideIn(delay: const Duration(milliseconds: 160), child: _interviewCard()),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          color: context.appBg,
          child: GradientButton(
            label: context.tr('Save My Interview'),
            icon: Icons.save,
            gradient: AppColors.orangeGradient,
            loading: _saving,
            onPressed: _save,
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 4),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      );

  Widget _personalCard() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(context.tr('Full Name')),
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            validator: Validators.fullName,
            decoration: InputDecoration(
              hintText: 'Ahmed Khan',
              prefixIcon: Icon(Icons.person, color: context.accent),
            ),
          ),
          const SizedBox(height: 12),
          _label(context.tr('Age')),
          TextFormField(
            controller: _age,
            keyboardType: TextInputType.number,
            validator: Validators.age,
            decoration: InputDecoration(
              hintText: '22',
              prefixIcon: Icon(Icons.cake, color: context.accent),
            ),
          ),
          const SizedBox(height: 12),
          _label(context.tr('Education')),
          DropdownButtonFormField<String>(
            value: _education,
            isExpanded: true,
            hint: const Text('Select education'),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.school, color: AppColors.secondary),
            ),
            items: AppConstants.educationLevels
                .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                .toList(),
            onChanged: (v) => setState(() => _education = v),
            validator: (v) => v == null ? 'Please select your education' : null,
          ),
        ],
      ),
    );
  }

  Widget _jobCard() {
    final featured = AppConstants.featuredJobs;
    final extra = (_job != null && !featured.any((j) => j.name == _job))
        ? AppConstants.jobByName(_job!)
        : null;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Job Category'),
          TextField(
            onChanged: (v) => setState(() => _jobQuery = v),
            decoration: const InputDecoration(
              hintText: 'Search jobs...',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 2.3,
            children: [
              for (final j in (_jobQuery.trim().isEmpty
                  ? [if (extra != null) extra, ...featured]
                  : AppConstants.jobs
                      .where((j) => j.name
                          .toLowerCase()
                          .contains(_jobQuery.trim().toLowerCase()))
                      .toList()))
                _jobTile(j),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _showAllJobs,
            icon: const Icon(Icons.search),
            label: const Text('Show All Jobs'),
          ),
          if (_submitted && _job == null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Please select a job',
                  style: TextStyle(color: AppColors.danger, fontSize: 12)),
            ),
          const SizedBox(height: 14),
          _label(context.tr('Company Name')),
          TextFormField(
            controller: _company,
            textCapitalization: TextCapitalization.words,
            validator: Validators.company,
            decoration: InputDecoration(
              hintText: 'Jazz, Telenor, Google, Bank Al Habib...',
              prefixIcon: Icon(Icons.business, color: context.accent),
              helperText: 'If you type company, AI will ask company-specific questions',
              helperMaxLines: 2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _jobTile(JobCategory j) {
    final sel = _job == j.name;
    return GestureDetector(
      onTap: () => setState(() => _job = j.name),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: sel ? context.blueHighlight : context.appCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: sel ? context.accent : context.appBorder,
            width: sel ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            CircleIcon(icon: j.icon, color: j.color, size: 36),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(j.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: context.headingColor)),
                  Text(j.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: AppColors.hint)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _interviewCard() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(context.tr('Interview Date')),
          _pickerField(
            icon: Icons.calendar_today,
            iconColor: AppColors.orange,
            text: _date == null ? 'Select date' : fmtDate(_date!),
            hasValue: _date != null,
            error: _submitted && _date == null ? 'Please select the interview date' : null,
            onTap: _pickDate,
          ),
          const SizedBox(height: 12),
          _label(context.tr('Interview Time')),
          _pickerField(
            icon: Icons.access_time,
            iconColor: context.accent,
            text: _time == null ? 'Select time' : _time!.format(context),
            hasValue: _time != null,
            error: _submitted && _time == null ? 'Please select the interview time' : null,
            onTap: _pickTime,
          ),
          const SizedBox(height: 12),
          _label('Interview Type'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AppConstants.interviewTypes.entries
                .map((e) => _choice(context.tr(e.value), _type == e.key,
                    () => setState(() => _type = e.key)))
                .toList(),
          ),
          const SizedBox(height: 12),
          _label(context.tr('English Level')),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AppConstants.englishLevels
                .map((e) =>
                    _choice(context.tr(e), _level == e, () => setState(() => _level = e)))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _choice(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      labelStyle: TextStyle(
        color: selected ? Colors.white : context.subColor,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _pickerField({
    required IconData icon,
    required Color iconColor,
    required String text,
    required bool hasValue,
    required VoidCallback onTap,
    String? error,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: iconColor),
          errorText: error,
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 15,
            color: hasValue ? context.headingColor : AppColors.hint,
          ),
        ),
      ),
    );
  }
}

/// Small "saved" message shown for 2 seconds after the interview is saved.
class _SavedDialog extends StatelessWidget {
  final String message;
  const _SavedDialog({required this.message});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 32,
              backgroundColor: AppColors.success,
              child: Icon(Icons.check, color: Colors.white, size: 36),
            ),
            const SizedBox(height: 16),
            Text('Your interview is saved!',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

/// Searchable list of all 25+ jobs.
class _AllJobsSheet extends StatefulWidget {
  const _AllJobsSheet();

  @override
  State<_AllJobsSheet> createState() => _AllJobsSheetState();
}

class _AllJobsSheetState extends State<_AllJobsSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final jobs = AppConstants.jobs
        .where((j) => j.name.toLowerCase().contains(_q.toLowerCase()))
        .toList();
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.85,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: AppColors.hint.o(0.5), borderRadius: BorderRadius.circular(4)),
            ),
            const SizedBox(height: 14),
            TextField(
              autofocus: false,
              onChanged: (v) => setState(() => _q = v),
              decoration: const InputDecoration(
                hintText: 'Search jobs...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: jobs.isEmpty
                  ? const Center(child: Text('No job found'))
                  : ListView.separated(
                      itemCount: jobs.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final j = jobs[i];
                        return ListTile(
                          leading: CircleIcon(icon: j.icon, color: j.color, size: 40),
                          title: Text(j.name),
                          subtitle: Text(j.subtitle),
                          onTap: () => Navigator.pop(context, j.name),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
