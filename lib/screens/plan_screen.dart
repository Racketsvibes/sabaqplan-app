import 'package:flutter/material.dart';
import '../api.dart';
import '../pdf/plan_pdf.dart';
import 'test_builder_screen.dart';

/// Lesson plan dekhna aur edit karna. Save dabane par server par update hota hai.
class PlanScreen extends StatefulWidget {
  final int planId;
  const PlanScreen({super.key, required this.planId});
  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  Map<String, dynamic>? _plan;
  String? _error;
  bool _dirty = false;
  bool _saving = false;
  bool _pdfBusy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await Api.instance.getPlan(widget.planId);
      if (mounted) setState(() => _plan = p);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Map<String, dynamic> get _c => _plan!['content'] as Map<String, dynamic>;
  Map<String, dynamic> get _header => _c['header'] as Map<String, dynamic>;
  bool get _rtl => _plan!['language'] == 'ur';
  List<String> _list(String key) => (_c[key] as List<dynamic>).map((e) => e.toString()).toList();
  List<Map<String, dynamic>> get _activities => (_c['activities'] as List<dynamic>).map((e) => Map<String, dynamic>.from(e as Map)).toList();

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await Api.instance.updatePlan(widget.planId, _c);
      if (mounted) {
        setState(() => _dirty = false);
        _snack('Save ho gaya');
      }
    } on ApiException catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// PDF mojooda (save na kiye hue changes samet) content se banta hai.
  Future<void> _pdf({required bool print}) async {
    setState(() => _pdfBusy = true);
    try {
      final bytes = await PlanPdf.build(_c, _plan!['language'] as String);
      final name = PlanPdf.fileName(_header);
      if (print) {
        await PlanPdf.printPdf(bytes, name);
      } else {
        await PlanPdf.share(bytes, name);
      }
    } catch (e) {
      _snack('PDF nahi ban saka: $e');
    } finally {
      if (mounted) setState(() => _pdfBusy = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Lesson plan delete karein?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Nahi')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Api.instance.deletePlan(widget.planId);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _editList(String key, String title) async {
    final ctrl = TextEditingController(text: _list(key).join('\n'));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: ctrl, minLines: 3, maxLines: 10, decoration: const InputDecoration(helperText: 'Har line aik item')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('OK')),
        ],
      ),
    );
    if (ok == true) {
      setState(() {
        _c[key] = ctrl.text.split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
        _dirty = true;
      });
    }
  }

  Future<void> _editText(String key, String title) async {
    final ctrl = TextEditingController(text: _c[key]?.toString() ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: ctrl, minLines: 2, maxLines: 8),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('OK')),
        ],
      ),
    );
    if (ok == true) {
      setState(() {
        _c[key] = ctrl.text.trim();
        _dirty = true;
      });
    }
  }

  Future<void> _editHeader() async {
    final school = TextEditingController(text: _header['school']?.toString() ?? '');
    final teacher = TextEditingController(text: _header['teacher']?.toString() ?? '');
    final chapter = TextEditingController(text: _header['chapter']?.toString() ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Header'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: school, decoration: const InputDecoration(labelText: 'School')),
          TextField(controller: teacher, decoration: const InputDecoration(labelText: 'Teacher')),
          TextField(controller: chapter, decoration: const InputDecoration(labelText: 'Chapter / Topic')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('OK')),
        ],
      ),
    );
    if (ok == true) {
      setState(() {
        _header['school'] = school.text.trim();
        _header['teacher'] = teacher.text.trim();
        _header['chapter'] = chapter.text.trim();
        _dirty = true;
      });
    }
  }

  /// index == null ho to nayi activity. Delete ke liye 'delete' wapas aata hai.
  Future<void> _editActivity(int? index) async {
    final acts = _activities;
    final a = index == null ? {'title': '', 'duration_min': 10, 'description': ''} : acts[index];
    final title = TextEditingController(text: a['title']?.toString() ?? '');
    final mins = TextEditingController(text: '${a['duration_min'] ?? 10}');
    final desc = TextEditingController(text: a['description']?.toString() ?? '');
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(index == null ? 'Nayi activity' : 'Activity edit'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: title, decoration: const InputDecoration(labelText: 'Title')),
            TextField(controller: mins, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Minutes')),
            TextField(controller: desc, minLines: 3, maxLines: 8, decoration: const InputDecoration(labelText: 'Description')),
          ]),
        ),
        actions: [
          if (index != null) TextButton(onPressed: () => Navigator.pop(ctx, 'delete'), child: const Text('Delete')),
          TextButton(onPressed: () => Navigator.pop(ctx, 'cancel'), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, 'ok'), child: const Text('OK')),
        ],
      ),
    );
    if (res == null || res == 'cancel') return;
    setState(() {
      if (res == 'delete' && index != null) {
        if (acts.length > 1) {
          acts.removeAt(index);
        } else {
          _snack('Kam az kam ek activity zaroori hai');
        }
      } else if (res == 'ok') {
        final item = {'title': title.text.trim(), 'duration_min': int.tryParse(mins.text.trim()) ?? 10, 'description': desc.text.trim()};
        if (index == null) {
          acts.add(item);
        } else {
          acts[index] = item;
        }
      }
      _c['activities'] = acts;
      _dirty = true;
    });
  }

  Widget _section(String title, VoidCallback onEdit, Widget child) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
            TextButton(onPressed: onEdit, child: const Text('Edit')),
          ]),
          child,
        ]),
      ),
    );
  }

  Widget _bullets(List<String> items) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [for (final s in items) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $s'))],
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lesson Plan'),
        actions: [
          if (_plan != null) IconButton(icon: const Icon(Icons.delete_outline), tooltip: 'Delete', onPressed: _delete),
        ],
      ),
      body: _error != null
          ? Center(child: Text(_error!))
          : _plan == null
              ? const Center(child: CircularProgressIndicator())
              : Directionality(
                  textDirection: _rtl ? TextDirection.rtl : TextDirection.ltr,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _section(
                        '${_header['subject']} - Grade ${_header['grade']}',
                        _editHeader,
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('School: ${_header['school']}'),
                          Text('Teacher: ${_header['teacher']}'),
                          Text('Topic: ${_header['chapter']}'),
                          Text('Date: ${_header['date']}'),
                        ]),
                      ),
                      _section('SLOs', () => _editList('slos', 'SLOs'), _bullets(_list('slos'))),
                      _section('Objectives', () => _editList('objectives', 'Objectives'), _bullets(_list('objectives'))),
                      _section('Materials', () => _editList('materials', 'Materials'), _bullets(_list('materials'))),
                      Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              const Expanded(child: Text('Activities', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                              TextButton(onPressed: () => _editActivity(null), child: const Text('+ Add')),
                            ]),
                            for (var i = 0; i < _activities.length; i++)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text('${_activities[i]['title']} (${_activities[i]['duration_min']} min)'),
                                subtitle: Text('${_activities[i]['description']}'),
                                trailing: const Icon(Icons.edit, size: 18),
                                onTap: () => _editActivity(i),
                              ),
                          ]),
                        ),
                      ),
                      _section('Assessment', () => _editList('assessment', 'Assessment'), _bullets(_list('assessment'))),
                      _section('Homework', () => _editText('homework', 'Homework'), Text('${_c['homework']}')),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: (_dirty && !_saving) ? _save : null,
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                        child: Text(_saving ? 'Save ho raha hai...' : (_dirty ? 'Changes save karein' : 'Saved')),
                      ),
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pdfBusy ? null : () => _pdf(print: false),
                            icon: const Icon(Icons.picture_as_pdf),
                            label: Text(_pdfBusy ? 'Ban raha hai...' : 'PDF / Share'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pdfBusy ? null : () => _pdf(print: true),
                            icon: const Icon(Icons.print),
                            label: const Text('Print'),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 8),
                      FilledButton.tonal(
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => TestBuilderScreen(planId: widget.planId))),
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                        child: const Text('Is Chapter ka Test banayen'),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
    );
  }
}
