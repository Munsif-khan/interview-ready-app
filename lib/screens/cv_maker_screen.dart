import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../models/cv_data.dart';
import '../providers/auth_provider.dart';
import '../utils/ui_helpers.dart';
import '../utils/validators.dart';
import '../widgets/app_card.dart';
import '../widgets/gradient_button.dart';
import '../widgets/state_views.dart';

typedef _Entry = Map<String, TextEditingController>;

const _educationFields = {'degree': 'Degree / course', 'school': 'School / university', 'year': 'Year'};
const _experienceFields = {
  'title': 'Job title',
  'company': 'Company',
  'period': 'Period (for example 2023 - 2025)',
  'details': 'What you did',
};

/// Free CV builder: fill the form, save it, preview it and export a PDF.
class CvMakerScreen extends StatefulWidget {
  const CvMakerScreen({super.key});

  @override
  State<CvMakerScreen> createState() => _CvMakerScreenState();
}

class _CvMakerScreenState extends State<CvMakerScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _location = TextEditingController();
  final _summary = TextEditingController();
  final _skills = TextEditingController();
  final List<_Entry> _education = [];
  final List<_Entry> _experience = [];

  bool _loading = true;
  bool _loadFailed = false;
  bool _saving = false;
  bool _dirty = false;
  String _template = 'classic';
  String _pdfUrl = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>();
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final cv = await auth.db.getCv(auth.uid).timeout(const Duration(seconds: 12));
      if (!mounted) return;
      _name.text = (cv?.name.isNotEmpty ?? false) ? cv!.name : (auth.userModel?.name ?? '');
      _email.text =
          (cv?.email.isNotEmpty ?? false) ? cv!.email : (auth.firebaseUser?.email ?? '');
      _phone.text = cv?.phone ?? '';
      _location.text = cv?.location ?? '';
      _summary.text = cv?.summary ?? '';
      _skills.text = cv?.skills.join(', ') ?? '';
      _template = cv?.template ?? 'classic';
      _pdfUrl = cv?.pdfUrl ?? '';
      for (final e in cv?.education ?? const <Map<String, String>>[]) {
        _education.add(_entry(_educationFields, e));
      }
      for (final e in cv?.experience ?? const <Map<String, String>>[]) {
        _experience.add(_entry(_experienceFields, e));
      }
      setState(() => _loading = false);
    } catch (_) {
      // Do not show an empty form: saving it could overwrite the saved CV.
      if (mounted) {
        setState(() {
          _loading = false;
          _loadFailed = true;
        });
      }
    }
  }

  _Entry _entry(Map<String, String> fields, [Map<String, String> values = const {}]) => {
        for (final k in fields.keys) k: TextEditingController(text: values[k] ?? ''),
      };

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _location, _summary, _skills]) {
      c.dispose();
    }
    for (final e in [..._education, ..._experience]) {
      for (final c in e.values) {
        c.dispose();
      }
    }
    super.dispose();
  }

  List<Map<String, String>> _values(List<_Entry> list) => [
        for (final e in list)
          if (e.values.any((c) => c.text.trim().isNotEmpty))
            e.map((k, c) => MapEntry(k, c.text.trim())),
      ];

  CvData _data(String uid) => CvData(
        uid: uid,
        name: _name.text.trim(),
        email: _email.text.trim(),
        phone: _phone.text.trim(),
        location: _location.text.trim(),
        summary: _summary.text.trim(),
        skills: _skills.text
            .split(RegExp(r'[,\n]'))
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList(),
        education: _values(_education),
        experience: _values(_experience),
        template: _template,
        pdfUrl: _pdfUrl,
      );

  bool _valid() {
    final ok = _form.currentState?.validate() ?? false;
    if (!ok) showAppSnack(context, 'Please check your name and email.', error: true);
    return ok;
  }

  Future<void> _save() async {
    if (!_valid()) return;
    final auth = context.read<AuthProvider>();
    setState(() => _saving = true);
    try {
      await auth.db.saveCv(_data(auth.uid)).timeout(const Duration(seconds: 10));
      _dirty = false;
      if (mounted) showAppSnack(context, 'CV saved.');
    } catch (_) {
      if (mounted) {
        showAppSnack(context, 'Not saved. Check your internet and try again.', error: true);
      }
    }
    if (mounted) setState(() => _saving = false);
  }

  void _preview() {
    if (!_valid()) return;
    final cv = _data(context.read<AuthProvider>().uid);
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('CV preview')),
        body: PdfPreview(
          build: (_) => _buildPdf(cv),
          pdfFileName: 'cv.pdf',
          canChangeOrientation: false,
          canChangePageFormat: false,
          canDebug: false,
        ),
      ),
    ));
  }

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave without saving?'),
        content: const Text('Your changes will be lost.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Stay')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Leave')),
        ],
      ),
    );
    if (leave != true || !mounted) return;
    setState(() => _dirty = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  Widget _field(TextEditingController c, String label,
          {String? Function(String?)? validator, int lines = 1}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextFormField(
          controller: c,
          validator: validator,
          minLines: lines,
          maxLines: lines == 1 ? 1 : lines + 4,
          decoration: InputDecoration(labelText: label),
        ),
      );

  Widget _section(String title, List<Widget> children) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              ...children,
            ],
          ),
        ),
      );

  Widget _list(String title, List<_Entry> list, Map<String, String> fields) => _section(title, [
        for (final e in list)
          Column(
            key: ObjectKey(e),
            children: [
              for (final f in fields.entries)
                _field(e[f.key]!, f.value, lines: f.key == 'details' ? 3 : 1),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: () => setState(() {
                    list.remove(e);
                    _dirty = true;
                  }),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remove'),
                ),
              ),
              const Divider(),
            ],
          ),
        OutlinedButton.icon(
          onPressed: () => setState(() {
            list.add(_entry(fields));
            _dirty = true;
          }),
          icon: const Icon(Icons.add),
          label: Text('Add ${title.toLowerCase()}'),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_loading) {
      body = const LoadingView(message: 'Loading your CV...');
    } else if (_loadFailed) {
      body = ErrorView(message: 'Could not load your saved CV.', onRetry: _load);
    } else {
      body = Form(
        key: _form,
        onChanged: () {
          if (!_dirty) setState(() => _dirty = true);
        },
        // A Column keeps every field alive, so nothing is lost while scrolling.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _section('Personal details', [
                _field(_name, 'Full name', validator: Validators.fullName),
                _field(_email, 'Email', validator: Validators.email),
                _field(_phone, 'Phone (optional)'),
                _field(_location, 'City / country (optional)'),
              ]),
              _section('Professional summary', [_field(_summary, 'Summary', lines: 3)]),
              _list('Education', _education, _educationFields),
              _list('Work experience', _experience, _experienceFields),
              _section('Skills', [_field(_skills, 'Skills, separated by commas', lines: 2)]),
              GradientButton(label: 'Save CV', loading: _saving, onPressed: _save),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _preview,
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('Preview and download PDF'),
              ),
            ],
          ),
        ),
      );
    }
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(appBar: AppBar(title: const Text('My CV')), body: body),
    );
  }
}

Future<Uint8List> _buildPdf(CvData cv) async {
  final blue = PdfColor.fromHex('#1E3A8A');
  final doc = pw.Document(title: 'CV - ${cv.name}');
  pw.Widget heading(String text) => pw.Container(
        margin: const pw.EdgeInsets.only(top: 14, bottom: 6),
        padding: const pw.EdgeInsets.only(bottom: 3),
        decoration: pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: blue))),
        child: pw.Text(text.toUpperCase(),
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: blue)),
      );
  String join(List<String?> parts) =>
      parts.where((p) => p != null && p.isNotEmpty).join('  |  ');

  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(40),
    build: (_) => [
      pw.Text(cv.name,
          style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: blue)),
      pw.SizedBox(height: 4),
      pw.Text(join([cv.email, cv.phone, cv.location])),
      if (cv.summary.isNotEmpty) ...[heading('Summary'), pw.Text(cv.summary)],
      if (cv.experience.isNotEmpty) heading('Work experience'),
      for (final e in cv.experience) ...[
        pw.Text(join([e['title'], e['company'], e['period']]),
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.Text(e['details'] ?? ''),
        pw.SizedBox(height: 8),
      ],
      if (cv.education.isNotEmpty) heading('Education'),
      for (final e in cv.education) pw.Text(join([e['degree'], e['school'], e['year']])),
      if (cv.skills.isNotEmpty) ...[heading('Skills'), pw.Text(cv.skills.join(', '))],
    ],
  ));
  return doc.save();
}
