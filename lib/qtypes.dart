const List<String> kTypes = ['mcq', 'tf', 'fill', 'short', 'long'];
const Map<String, String> kTypeLabel = {
  'mcq': 'MCQ', 'tf': 'True / False', 'fill': 'Fill in the blanks', 'short': 'Chhote sawal', 'long': 'Lambe sawal',
};
const Map<String, double> kDefaultMarks = {'mcq': 1, 'tf': 1, 'fill': 1, 'short': 2, 'long': 5};
String fmtMarks(num m) => m == m.roundToDouble() ? m.toInt().toString() : m.toString();
