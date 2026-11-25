/// Lesson plan ke JSON se printable HTML banata hai (English LTR / Urdu RTL).
/// CSS alag file (assets/pdf/plan.css) mein hai, taake test aur app dono wahi use karein.

String _esc(Object? v) => (v ?? '')
    .toString()
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

const Map<String, Map<String, String>> _t = {
  'en': {
    'title': 'Lesson Plan', 'school': 'School', 'teacher': 'Teacher', 'grade': 'Grade', 'subject': 'Subject',
    'topic': 'Topic / Chapter', 'date': 'Date', 'slos': 'Student Learning Outcomes (SLOs)', 'objectives': 'Objectives',
    'materials': 'Materials / Resources', 'activities': 'Activities', 'assessment': 'Assessment', 'homework': 'Homework',
    'no': '#', 'activity': 'Activity', 'time': 'Time', 'details': 'Details', 'min': 'min', 'footer': 'Generated with Teacher Planner',
  },
  'ur': {
    'title': 'لیسن پلان', 'school': 'اسکول', 'teacher': 'استاد', 'grade': 'جماعت', 'subject': 'مضمون',
    'topic': 'عنوان / سبق', 'date': 'تاریخ', 'slos': 'تدریسی نتائج (SLOs)', 'objectives': 'مقاصد',
    'materials': 'تدریسی سامان', 'activities': 'سرگرمیاں', 'assessment': 'جائزہ', 'homework': 'گھر کا کام',
    'no': 'نمبر', 'activity': 'سرگرمی', 'time': 'وقت', 'details': 'تفصیل', 'min': 'منٹ', 'footer': 'Teacher Planner سے تیار کردہ',
  },
};

String _list(List<dynamic> items) => '<ul>${items.map((e) => '<li>${_esc(e)}</li>').join()}</ul>';

String buildPlanHtml(Map<String, dynamic> content, String language, String css) {
  final l = _t[language] ?? _t['en']!;
  final h = (content['header'] as Map<String, dynamic>?) ?? {};
  final acts = (content['activities'] as List<dynamic>? ?? []);
  final rows = StringBuffer();
  for (var i = 0; i < acts.length; i++) {
    final a = acts[i] as Map<String, dynamic>;
    rows.write('<tr><td class="n">${i + 1}</td><td><b>${_esc(a['title'])}</b></td>'
        '<td class="t">${_esc(a['duration_min'])} ${l['min']}</td><td>${_esc(a['description'])}</td></tr>');
  }
  final b = StringBuffer();
  b.write('<!DOCTYPE html><html lang="$language" dir="${language == 'ur' ? 'rtl' : 'ltr'}"><head><meta charset="utf-8">');
  b.write('<style>$css</style></head><body class="${language == 'ur' ? 'ur' : 'en'}">');
  b.write('<h1>${l['title']}</h1>');
  b.write('<table class="head">'
      '<tr><td class="k">${l['school']}</td><td>${_esc(h['school'])}</td><td class="k">${l['teacher']}</td><td>${_esc(h['teacher'])}</td></tr>'
      '<tr><td class="k">${l['grade']}</td><td>${_esc(h['grade'])}</td><td class="k">${l['subject']}</td><td>${_esc(h['subject'])}</td></tr>'
      '<tr><td class="k">${l['topic']}</td><td>${_esc(h['chapter'])}</td><td class="k">${l['date']}</td><td>${_esc(h['date'])}</td></tr>'
      '</table>');
  b.write('<h2>${l['slos']}</h2>${_list(content['slos'] as List<dynamic>? ?? [])}');
  b.write('<h2>${l['objectives']}</h2>${_list(content['objectives'] as List<dynamic>? ?? [])}');
  b.write('<h2>${l['materials']}</h2>${_list(content['materials'] as List<dynamic>? ?? [])}');
  b.write('<h2>${l['activities']}</h2><table class="act"><thead><tr><th>${l['no']}</th><th>${l['activity']}</th>'
      '<th>${l['time']}</th><th>${l['details']}</th></tr></thead><tbody>$rows</tbody></table>');
  b.write('<h2>${l['assessment']}</h2>${_list(content['assessment'] as List<dynamic>? ?? [])}');
  b.write('<h2>${l['homework']}</h2><p>${_esc(content['homework'])}</p>');
  b.write('<div class="footer">${l['footer']}</div></body></html>');
  return b.toString();
}
