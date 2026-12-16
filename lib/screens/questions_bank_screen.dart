import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Questions Bank: works offline. Reads assets/data/questions_bank.json
/// (fields: category, question, answer, tip). Search + category chips + best answers.
class QuestionsBankScreen extends StatefulWidget {
  const QuestionsBankScreen({super.key});

  @override
  State<QuestionsBankScreen> createState() => _QuestionsBankScreenState();
}

class _QuestionsBankScreenState extends State<QuestionsBankScreen> {
  List<Map<String, dynamic>> _all = [];
  bool _loading = true;
  String? _error;
  String _category = 'All';
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      var raw = await rootBundle.loadString('assets/data/questions_bank.json');
      // Remove a hidden BOM / whitespace that makes jsonDecode fail on Windows-saved files.
      raw = raw.replaceFirst(RegExp(r'^[\uFEFF\s]+'), '').trim();
      final decoded = jsonDecode(raw);
      final rawList = decoded is List
          ? decoded
          : (decoded is Map && decoded['questions'] is List
              ? decoded['questions'] as List
              : <dynamic>[]);
      final list = <Map<String, dynamic>>[];
      for (final e in rawList) {
        if (e is! Map) continue; // skip malformed entries instead of failing everything
        final m = Map<String, dynamic>.from(e);
        if ((m['question'] ?? '').toString().trim().isEmpty) continue;
        list.add(m);
      }
      if (list.isEmpty) throw const FormatException('No questions found in file.');
      final cats = <String>{};
      for (final q in list) {
        final c = (q['category'] ?? '').toString();
        if (c.isNotEmpty) cats.add(c);
      }
      if (!mounted) return;
      setState(() {
        _all = list;
        _cats = ['All', ...cats.toList()..sort()];
        _loading = false;
      });
    } catch (e) {
      debugPrint('QuestionsBank load error: $e');
      if (!mounted) return;
      setState(() {
        _error = 'Could not load the questions.';
        _loading = false;
      });
    }
  }

  List<String> _cats = ['All'];

  List<String> get _categories => _cats;

  List<Map<String, dynamic>> get _shown {
    final q = _query.trim().toLowerCase();
    return _all.where((e) {
      if (_category != 'All' && e['category'] != _category) return false;
      if (q.isEmpty) return true;
      return (e['question'] ?? '').toString().toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Interview Questions')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _load, child: const Text('Try again')),
                    ],
                  ),
                )
              : _content(),
    );
  }

  Widget _content() {
    final items = _shown;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
              hintText: 'Search questions...',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final c = _categories[i];
              return ChoiceChip(
                label: Text(c),
                selected: _category == c,
                onSelected: (_) => setState(() => _category = c),
              );
            },
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const Center(child: Text('No questions found.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  itemBuilder: (_, i) => _QuestionCard(item: items[i]),
                ),
        ),
      ],
    );
  }
}

class _QuestionCard extends StatefulWidget {
  final Map<String, dynamic> item;
  const _QuestionCard({required this.item});

  @override
  State<_QuestionCard> createState() => _QuestionCardState();
}

class _QuestionCardState extends State<_QuestionCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final q = widget.item;
    final answer = (q['answer'] ?? '').toString();
    final tip = (q['tip'] ?? '').toString();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text((q['category'] ?? '').toString(),
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            Text((q['question'] ?? '').toString(),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => setState(() => _open = !_open),
              icon: Icon(_open ? Icons.expand_less : Icons.expand_more),
              label: Text(_open ? 'Hide answer' : 'Show best answer'),
            ),
            if (_open) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(answer.isEmpty ? 'No answer available.' : answer),
              ),
              if (tip.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline, size: 18, color: Color(0xFF0EA5E9)),
                    const SizedBox(width: 6),
                    Expanded(child: Text('Tip: $tip')),
                  ],
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
