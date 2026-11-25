import 'package:flutter/material.dart';
import '../api.dart';
import '../pdf/plan_pdf.dart';
import '../qtypes.dart';
import 'question_editor.dart';

/// Bana hua test: dekhna, sawal hatana/edit karna, Question Paper aur Answer Key PDF.
class TestScreen extends StatefulWidget {
  final int testId;
  const TestScreen({super.key, required this.testId});
  @override
  State<TestScreen> createState() => _TestScreenState();
}

class _TestScreenState extends State<TestScreen> {
  Map<String, dynamic>? _t;
  List<Map<String, dynamic>> _qs = [];
  String? _error;
  bool _dirty = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final t = await Api.instance.getTest(widget.testId);
      if (!mounted) return;
      setState(() {
        _t = t;
        _qs = (t['questions'] as List<dynamic>).map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _dirty = false;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  Map<String, dynamic> get _header => Map<String, dynamic>.from(_t!['header'] as Map);
  double get _total => _qs.fold<double>(0, (a, q) => a + (q['marks'] as num).toDouble());

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final t = await Api.instance.updateTest(widget.testId, {'question_ids': _qs.map((q) => q['id']).toList()});
      if (mounted) setState(() { _t = t; _dirty = false; });
      _snack('Save ho gaya');
    } on ApiException catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editQuestion(Map<String, dynamic> q) async {
    final r = await showQuestionEditor(context, existing: q);
    if (r == null) return;
    try {
      await Api.instance.updateQuestion(q['id'] as int, r);
      if (!mounted) return;
      setState(() {
        final i = _qs.indexWhere((x) => x['id'] == q['id']);
        if (i >= 0) _qs[i] = {..._qs[i], ...r};
      });
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _editHeader() async {
    final h = _header;
    final title = TextEditingController(text: _t!['title']?.toString() ?? '');
    final school = TextEditingController(text: h['school']?.toString() ?? '');
    final date = TextEditingController(text: h['date']?.toString() ?? '');
    final mins = TextEditingController(text: '${h['time_minutes'] ?? 60}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Test ki tafseel'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: title, decoration: const InputDecoration(labelText: 'Test ka naam')),
            TextField(controller: school, decoration: const InputDecoration(labelText: 'School')),
            TextField(controller: date, decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)')),
            TextField(controller: mins, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Waqt (minutes)')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('OK')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final t = await Api.instance.updateTest(widget.testId, {
        'title': title.text.trim().isEmpty ? _t!['title'] : title.text.trim(),
        'header': {'school': school.text.trim(), 'date': date.text.trim(), 'time_minutes': int.tryParse(mins.text.trim()) ?? 60},
      });
      if (mounted) setState(() => _t = t);
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _pdf({required bool answerKey, required bool print}) async {
    setState(() => _busy = true);
    try {
      final test = {..._t!, 'questions': _qs, 'total_marks': _total};
      final bytes = await PlanPdf.buildTest(test, answerKey: answerKey);
      final name = PlanPdf.testFileName(test, answerKey);
      if (print) {
        await PlanPdf.printPdf(bytes, name);
      } else {
        await PlanPdf.share(bytes, name);
      }
    } catch (e) {
      _snack('PDF nahi ban saka: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Test delete karein?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Nahi')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Api.instance.deleteTest(widget.testId);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rtl = _t?['language'] == 'ur';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Test'),
        actions: [
          if (_t != null)
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'print_paper') _pdf(answerKey: false, print: true);
                if (v == 'print_key') _pdf(answerKey: true, print: true);
                if (v == 'header') _editHeader();
                if (v == 'delete') _delete();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'header', child: Text('Test ki tafseel edit')),
                PopupMenuItem(value: 'print_paper', child: Text('Question Paper print')),
                PopupMenuItem(value: 'print_key', child: Text('Answer Key print')),
                PopupMenuItem(value: 'delete', child: Text('Test delete')),
              ],
            ),
        ],
      ),
      body: _error != null
          ? Center(child: Text(_error!))
          : _t == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(padding: const EdgeInsets.all(16), children: [
                  Card(
                    child: ListTile(
                      title: Text('${_t!['title']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${_qs.length} sawal  |  ${fmtMarks(_total)} marks  |  ${_header['time_minutes'] ?? 60} min'),
                      trailing: const Icon(Icons.edit, size: 18),
                      onTap: _editHeader,
                    ),
                  ),
                  Directionality(
                    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                    child: Column(children: [
                      for (final t in kTypes) ...[
                        if (_qs.any((q) => q['type'] == t))
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Padding(padding: const EdgeInsets.only(top: 14, bottom: 4), child: Text(kTypeLabel[t]!, style: const TextStyle(fontWeight: FontWeight.bold))),
                          ),
                        for (final q in _qs.where((q) => q['type'] == t))
                          Card(
                            child: ListTile(
                              title: Text('${q['question_text']}'),
                              subtitle: q['type'] == 'mcq'
                                  ? Text('${(q['options'] as List).asMap().entries.map((e) => '${'ABCD'[e.key]}) ${e.value}').join('   ')}\nJawab: ${q['answer_text']}  |  ${fmtMarks(q['marks'] as num)} marks')
                                  : Text('Jawab: ${q['answer_text']}  |  ${fmtMarks(q['marks'] as num)} marks'),
                              isThreeLine: q['type'] == 'mcq',
                              onTap: () => _editQuestion(q),
                              trailing: IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                tooltip: 'Test se hatayen',
                                onPressed: _qs.length <= 1
                                    ? null
                                    : () => setState(() {
                                          _qs.remove(q);
                                          _dirty = true;
                                        }),
                              ),
                            ),
                          ),
                      ],
                    ]),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: (_dirty && !_busy) ? _save : null,
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                    child: Text(_dirty ? 'Changes save karein' : 'Saved'),
                  ),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : () => _pdf(answerKey: false, print: false),
                        icon: const Icon(Icons.description),
                        label: const Text('Question Paper'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : () => _pdf(answerKey: true, print: false),
                        icon: const Icon(Icons.key),
                        label: const Text('Answer Key'),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 24),
                ]),
    );
  }
}
