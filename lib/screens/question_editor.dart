import 'package:flutter/material.dart';
import '../qtypes.dart';

/// Sawal likhne ya edit karne ka dialog. Wapas wahi map deta hai jo server ko bhejna hai (ya null).
Future<Map<String, dynamic>?> showQuestionEditor(BuildContext context, {Map<String, dynamic>? existing}) {
  String type = existing?['type']?.toString() ?? 'short';
  final text = TextEditingController(text: existing?['question_text']?.toString() ?? '');
  final ans = TextEditingController(text: (existing != null && type != 'mcq' && type != 'tf') ? existing['answer_text'].toString() : '');
  final opts = List.generate(4, (i) {
    final o = existing?['options'];
    return TextEditingController(text: (o is List && o.length > i) ? o[i].toString() : '');
  });
  String letter = (type == 'mcq' && existing != null) ? existing['answer_text'].toString() : 'A';
  String tf = (type == 'tf' && existing != null) ? existing['answer_text'].toString() : 'true';
  final marks = TextEditingController(text: fmtMarks((existing?['marks'] as num?) ?? kDefaultMarks[type]!));
  String diff = existing?['difficulty']?.toString() ?? 'medium';
  String? err;

  return showDialog<Map<String, dynamic>>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        title: Text(existing == null ? 'Apna Sawal Likhein' : 'Sawal edit'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (existing == null)
              DropdownButtonFormField<String>(
                value: type,
                decoration: const InputDecoration(labelText: 'Sawal ki qisam'),
                items: [for (final t in kTypes) DropdownMenuItem(value: t, child: Text(kTypeLabel[t]!))],
                onChanged: (v) => setS(() {
                  type = v ?? type;
                  marks.text = fmtMarks(kDefaultMarks[type]!);
                }),
              ),
            TextField(controller: text, minLines: 2, maxLines: 6, decoration: const InputDecoration(labelText: 'Sawal')),
            if (type == 'mcq') ...[
              for (var i = 0; i < 4; i++) TextField(controller: opts[i], decoration: InputDecoration(labelText: 'Option ${'ABCD'[i]}')),
              DropdownButtonFormField<String>(
                value: letter,
                decoration: const InputDecoration(labelText: 'Sahi jawab'),
                items: [for (final l in ['A', 'B', 'C', 'D']) DropdownMenuItem(value: l, child: Text(l))],
                onChanged: (v) => setS(() => letter = v ?? letter),
              ),
            ] else if (type == 'tf')
              DropdownButtonFormField<String>(
                value: tf,
                decoration: const InputDecoration(labelText: 'Sahi jawab'),
                items: const [DropdownMenuItem(value: 'true', child: Text('True')), DropdownMenuItem(value: 'false', child: Text('False'))],
                onChanged: (v) => setS(() => tf = v ?? tf),
              )
            else
              TextField(controller: ans, minLines: 1, maxLines: 5, decoration: const InputDecoration(labelText: 'Jawab / marking scheme')),
            Row(children: [
              Expanded(child: TextField(controller: marks, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Marks'))),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: diff,
                  decoration: const InputDecoration(labelText: 'Difficulty'),
                  items: const [
                    DropdownMenuItem(value: 'easy', child: Text('Asan')),
                    DropdownMenuItem(value: 'medium', child: Text('Darmiyana')),
                    DropdownMenuItem(value: 'hard', child: Text('Mushkil')),
                  ],
                  onChanged: (v) => setS(() => diff = v ?? diff),
                ),
              ),
            ]),
            if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: const TextStyle(color: Colors.red))),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final m = double.tryParse(marks.text.trim());
              if (text.text.trim().isEmpty) return setS(() => err = 'Sawal likhein');
              if (m == null || m < 0.5) return setS(() => err = 'Marks sahi likhein (kam az kam 0.5)');
              if (type == 'mcq' && opts.any((c) => c.text.trim().isEmpty)) return setS(() => err = 'Chaaron options likhein');
              if (type != 'mcq' && type != 'tf' && ans.text.trim().isEmpty) return setS(() => err = 'Jawab likhein');
              Navigator.pop(ctx, {
                'type': type,
                'question_text': text.text.trim(),
                if (type == 'mcq') 'options': opts.map((c) => c.text.trim()).toList(),
                'answer_text': type == 'mcq' ? letter : (type == 'tf' ? tf : ans.text.trim()),
                'difficulty': diff,
                'marks': m,
              });
            },
            child: const Text('OK'),
          ),
        ],
      ),
    ),
  );
}
