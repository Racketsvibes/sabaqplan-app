/// Test ka Question Paper aur Answer Key (English LTR / Urdu RTL). CSS: assets/pdf/plan.css

String _esc(Object? v) => (v ?? '')
    .toString()
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

String _m(num v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

const List<String> _types = ['mcq', 'tf', 'fill', 'short', 'long'];

const Map<String, Map<String, String>> _t = {
  'en': {
    'school': 'School', 'grade': 'Class', 'subject': 'Subject', 'topic': 'Topic / Chapter', 'date': 'Date', 'time': 'Time Allowed',
    'total': 'Total Marks', 'name': 'Name', 'roll': 'Roll No.', 'min': 'min', 'section': 'Section', 'key': 'Answer Key / Marking Scheme',
    'teacher': '(Teacher copy)', 'marks': 'Marks', 'true': 'True', 'false': 'False', 'no': '#', 'answer': 'Answer',
    'mcq': 'Multiple Choice Questions', 'mcq_i': 'Choose the correct answer.',
    'tf': 'True / False', 'tf_i': 'Write True or False.',
    'fill': 'Fill in the Blanks', 'fill_i': 'Fill in the blanks.',
    'short': 'Short Questions', 'short_i': 'Answer the following questions briefly.',
    'long': 'Long Questions', 'long_i': 'Answer the following questions in detail.',
    'letters': 'ABCDE', 'o1': ')', 'footer': 'Generated with Teacher Planner',
  },
  'ur': {
    'school': 'اسکول', 'grade': 'جماعت', 'subject': 'مضمون', 'topic': 'عنوان / سبق', 'date': 'تاریخ', 'time': 'وقت',
    'total': 'کل نمبر', 'name': 'نام', 'roll': 'رول نمبر', 'min': 'منٹ', 'section': 'حصہ', 'key': 'جوابات / مارکنگ سکیم',
    'teacher': '(استاد کے لیے)', 'marks': 'نمبر', 'true': 'صحیح', 'false': 'غلط', 'no': 'نمبر', 'answer': 'جواب',
    'mcq': 'کثیر الانتخابی سوالات', 'mcq_i': 'درست جواب کا انتخاب کریں۔',
    'tf': 'صحیح / غلط', 'tf_i': 'صحیح یا غلط لکھیں۔',
    'fill': 'خالی جگہ پُر کریں', 'fill_i': 'خالی جگہیں پُر کریں۔',
    'short': 'مختصر سوالات', 'short_i': 'مختصر جواب دیں۔',
    'long': 'تفصیلی سوالات', 'long_i': 'تفصیل سے جواب دیں۔',
    'letters': 'الف|ب|ج|د|ہ', 'o1': ')', 'footer': 'Teacher Planner سے تیار کردہ',
  },
};

List<String> _letters(Map<String, String> l) => l['letters']!.contains('|') ? l['letters']!.split('|') : l['letters']!.split('');

String buildTestHtml(Map<String, dynamic> test, String language, String css, {required bool answerKey}) {
  final l = _t[language] ?? _t['en']!;
  final lt = _letters(l);
  final h = (test['header'] as Map?)?.cast<String, dynamic>() ?? {};
  final qs = (test['questions'] as List<dynamic>).map((e) => (e as Map).cast<String, dynamic>()).toList();
  final total = (test['total_marks'] as num?) ?? qs.fold<double>(0, (a, q) => a + (q['marks'] as num));
  final b = StringBuffer();
  b.write('<!DOCTYPE html><html lang="$language" dir="${language == 'ur' ? 'rtl' : 'ltr'}"><head><meta charset="utf-8">');
  b.write('<style>$css</style></head><body class="${language == 'ur' ? 'ur' : 'en'}">');
  b.write('<h1>${_esc(test['title'])}${answerKey ? '<br><small style="font-size:12pt">${l['key']} ${l['teacher']}</small>' : ''}</h1>');
  b.write('<table class="head">'
      '<tr><td class="k">${l['school']}</td><td>${_esc(h['school'])}</td><td class="k">${l['grade']}</td><td>${_esc(h['grade'])}</td></tr>'
      '<tr><td class="k">${l['subject']}</td><td>${_esc(h['subject'])}</td><td class="k">${l['date']}</td><td>${_esc(h['date'])}</td></tr>'
      '<tr><td class="k">${l['topic']}</td><td>${_esc(h['chapter'])}</td><td class="k">${l['time']} / ${l['total']}</td>'
      '<td>${_esc(h['time_minutes'] ?? 60)} ${l['min']} / ${_m(total)}</td></tr></table>');
  if (!answerKey) b.write('<table class="student"><tr><td>${l['name']}:</td><td>${l['roll']}:</td></tr></table>');

  var n = 0;
  var sec = 0;
  for (final t in _types) {
    final group = qs.where((q) => q['type'] == t).toList();
    if (group.isEmpty) continue;
    final sum = group.fold<double>(0, (a, q) => a + (q['marks'] as num));
    final allSame = group.every((q) => q['marks'] == group.first['marks']);
    final calc = allSame ? '${group.length} × ${_m(group.first['marks'] as num)} = ${_m(sum)}' : '${l['marks']}: ${_m(sum)}';
    b.write('<div class="sec">${l['section']} ${lt[sec]}: ${l[t]} ($calc)</div>');
    if (!answerKey) b.write('<div class="inst">${l['${t}_i']}</div>');
    sec++;
    for (final q in group) {
      n++;
      final marks = '[${_m(q['marks'] as num)}]';
      if (answerKey) {
        b.write('<div class="q"><div class="qrow"><span class="qn">$n.</span><span class="qt">${_esc(q['question_text'])}<br>'
            '<b>${l['answer']}:</b> ${_answerText(q, l, lt)}</span><span class="qm">$marks</span></div></div>');
      } else {
        b.write('<div class="q"><div class="qrow"><span class="qn">$n.</span><span class="qt">${_esc(q['question_text'])}</span><span class="qm">$marks</span></div>');
        if (t == 'mcq') {
          final o = (q['options'] as List<dynamic>? ?? []);
          b.write('<table class="opts">');
          for (var i = 0; i < 4 && i < o.length; i += 2) {
            b.write('<tr><td>${lt[i]}${l['o1']} ${_esc(o[i])}</td>');
            b.write(i + 1 < o.length ? '<td>${lt[i + 1]}${l['o1']} ${_esc(o[i + 1])}</td></tr>' : '<td></td></tr>');
          }
          b.write('</table>');
        } else if (t == 'short') {
          b.write('<div class="ln"></div><div class="ln"></div>');
        } else if (t == 'long') {
          b.write('<div class="ln"></div><div class="ln"></div><div class="ln"></div><div class="ln"></div><div class="ln"></div>');
        }
        b.write('</div>');
      }
    }
  }
  b.write('<div class="footer">${l['footer']}</div></body></html>');
  return b.toString();
}

String _answerText(Map<String, dynamic> q, Map<String, String> l, List<String> lt) {
  final a = '${q['answer_text']}';
  if (q['type'] == 'mcq') {
    final i = 'ABCD'.indexOf(a.toUpperCase());
    final o = (q['options'] as List<dynamic>? ?? []);
    return i >= 0 && i < o.length ? '${lt[i]}${l['o1']} ${_esc(o[i])}' : _esc(a);
  }
  if (q['type'] == 'tf') return a == 'true' ? l['true']! : l['false']!;
  return _esc(a);
}
