import 'package:flutter/material.dart';
import '../api.dart';
import '../qtypes.dart';
import 'question_editor.dart';
import 'test_screen.dart';

/// Lesson plan ke question bank se test banana: Auto (tadad chunein) ya Manual (khud sawal chunein).
class TestBuilderScreen extends StatefulWidget {
  final int planId;
  const TestBuilderScreen({super.key, required this.planId});
  @override
  State<TestBuilderScreen> createState() => _TestBuilderScreenState();
}

class _TestBuilderScreenState extends State<TestBuilderScreen> {
  bool _loading = true;
  bool _busy = false;
  String? _error;
  List<Map<String, dynamic>> _bank = [];
  bool _auto = true;
  String _diff = 'mixed';
  final Map<String, int> _counts = {'mcq': 5, 'tf': 3, 'fill': 2, 'short': 2, 'long': 1};
  final Set<int> _picked = {};
  final _title = TextEditingController();
  final _mins = TextEditingController(text: '60');

  @override
  void initState() {
    super.initState();
    _loadBank();
  }

  @override
  void dispose() {
    _title.dispose();
    _mins.dispose();
    super.dispose();
  }

  Future<void> _loadBank() async {
    try {
      final b = await Api.instance.questionBank(widget.planId);
      if (!mounted) return;
      setState(() {
        _bank = b;
        _loading = false;
        for (final t in kTypes) {
          final a = _avail(t);
          if ((_counts[t] ?? 0) > a) _counts[t] = a;
        }
      });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  int _avail(String t) => _bank.where((q) => q['type'] == t).length;
  double _avgMarks(String t) {
    final l = _bank.where((q) => q['type'] == t).toList();
    if (l.isEmpty) return kDefaultMarks[t]!;
    return l.fold<double>(0, (a, q) => a + (q['marks'] as num).toDouble()) / l.length;
  }

  int get _totalQ => _auto ? _counts.values.fold(0, (a, b) => a + b) : _picked.length;
  double get _totalMarks => _auto
      ? kTypes.fold<double>(0, (a, t) => a + (_counts[t] ?? 0) * _avgMarks(t))
      : _bank.where((q) => _picked.contains(q['id'])).fold<double>(0, (a, q) => a + (q['marks'] as num).toDouble());

  Future<void> _addOwn() async {
    final q = await showQuestionEditor(context);
    if (q == null) return;
    try {
      await Api.instance.addQuestion(widget.planId, q);
      await _loadBank();
      _snack('Sawal bank mein add ho gaya');
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _more() async {
    String type = 'mcq';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Mazeed 5 sawal banayen'),
          content: DropdownButtonFormField<String>(
            value: type,
            items: [for (final t in kTypes) DropdownMenuItem(value: t, child: Text(kTypeLabel[t]!))],
            onChanged: (v) => setS(() => type = v ?? type),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Banayen')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      final n = await Api.instance.moreQuestions(widget.planId, type, 5);
      await _loadBank();
      _snack('$n naye sawal add hue');
    } on ApiException catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create() async {
    if (_totalQ == 0) {
      _snack('Kam az kam ek sawal chunein');
      return;
    }
    final body = <String, dynamic>{
      'plan_id': widget.planId,
      if (_title.text.trim().isNotEmpty) 'title': _title.text.trim(),
      'header': {'time_minutes': int.tryParse(_mins.text.trim()) ?? 60},
    };
    if (_auto) {
      body['auto'] = {'counts': _counts, 'difficulty': _diff};
    } else {
      body['question_ids'] = _bank.where((q) => _picked.contains(q['id'])).map((q) => q['id']).toList();
    }
    setState(() => _busy = true);
    try {
      final t = await Api.instance.createTest(body);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => TestScreen(testId: int.parse('${t['id']}'))));
    } on ApiException catch (e) {
      _snack(e.message); // credits khatam / sawal kam
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _counter(String t) {
    final n = _counts[t] ?? 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(children: [
        Expanded(child: Text('${kTypeLabel[t]}  (bank: ${_avail(t)})')),
        IconButton(onPressed: n > 0 ? () => setState(() => _counts[t] = n - 1) : null, icon: const Icon(Icons.remove_circle_outline)),
        SizedBox(width: 28, child: Text('$n', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold))),
        IconButton(onPressed: n < _avail(t) ? () => setState(() => _counts[t] = n + 1) : null, icon: const Icon(Icons.add_circle_outline)),
      ]),
    );
  }

  List<Widget> _manualList() {
    final w = <Widget>[];
    for (final t in kTypes) {
      final qs = _bank.where((q) => q['type'] == t).toList();
      if (qs.isEmpty) continue;
      w.add(Padding(padding: const EdgeInsets.only(top: 12, bottom: 4), child: Text(kTypeLabel[t]!, style: const TextStyle(fontWeight: FontWeight.bold))));
      for (final q in qs) {
        final id = q['id'] as int;
        w.add(Card(
          child: CheckboxListTile(
            value: _picked.contains(id),
            onChanged: (v) => setState(() => v == true ? _picked.add(id) : _picked.remove(id)),
            title: Text('${q['question_text']}', maxLines: 3, overflow: TextOverflow.ellipsis),
            subtitle: Text('Jawab: ${q['answer_text']}  |  ${fmtMarks(q['marks'] as num)} marks  |  ${q['difficulty']}', maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
        ));
      }
    }
    return w;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Test Builder')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : ListView(padding: const EdgeInsets.all(16), children: [
                  TextField(controller: _title, decoration: const InputDecoration(labelText: 'Test ka naam (optional)', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(controller: _mins, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Waqt (minutes)', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  SegmentedButton<bool>(
                    segments: const [ButtonSegment(value: true, label: Text('Auto')), ButtonSegment(value: false, label: Text('Manual'))],
                    selected: {_auto},
                    onSelectionChanged: (s) => setState(() => _auto = s.first),
                  ),
                  const SizedBox(height: 8),
                  if (_auto) ...[
                    for (final t in kTypes) _counter(t),
                    const SizedBox(height: 4),
                    Wrap(spacing: 8, children: [
                      for (final d in const {'mixed': 'Mix', 'easy': 'Asan', 'medium': 'Darmiyana', 'hard': 'Mushkil'}.entries)
                        ChoiceChip(label: Text(d.value), selected: _diff == d.key, onSelected: (_) => setState(() => _diff = d.key)),
                    ]),
                  ] else
                    ..._manualList(),
                  const Divider(height: 28),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('$_totalQ sawal', style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text('Total marks: ${fmtMarks(double.parse(_totalMarks.toStringAsFixed(1)))}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ]),
                  const SizedBox(height: 12),
                  OutlinedButton(onPressed: _busy ? null : _addOwn, child: const Text('Apna Sawal Likhein')),
                  const SizedBox(height: 8),
                  OutlinedButton(onPressed: _busy ? null : _more, child: const Text('Mazeed sawal banayen')),
                  const SizedBox(height: 8),
                  const Text('Test banane par 1 test credit lagta hai. Test edit aur PDF dobara banana free hai.', style: TextStyle(fontSize: 12)),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _busy ? null : _create,
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    child: _busy ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Test banayen'),
                  ),
                  const SizedBox(height: 24),
                ]),
    );
  }
}
