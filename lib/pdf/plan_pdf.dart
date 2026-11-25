import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'plan_html.dart';
import 'test_html.dart';

/// PDF phone par banta hai (Android WebView ke zariye), taake Urdu Nastaliq ki shaping sahi aaye.
class PlanPdf {
  static Future<String> _css(String language) async {
    var css = await rootBundle.loadString('assets/pdf/plan.css');
    var fontUrl = '';
    if (language == 'ur') {
      // WebView Flutter assets nahi parh sakta, isliye font ko data: URL bana kar CSS mein daalte hain
      final data = await rootBundle.load('assets/fonts/NotoNastaliqUrdu.ttf');
      fontUrl = 'data:font/ttf;base64,${base64Encode(data.buffer.asUint8List())}';
    }
    return css.replaceAll('{{FONT_URL}}', fontUrl);
  }

  // Margins CSS ke @page se aate hain, isliye yahan zero
  static Future<Uint8List> _render(String html) => Printing.convertHtml(format: PdfPageFormat.a4.copyWith(marginTop: 0, marginBottom: 0, marginLeft: 0, marginRight: 0), html: html);

  static Future<Uint8List> build(Map<String, dynamic> content, String language) async =>
      _render(buildPlanHtml(content, language, await _css(language)));

  /// Question Paper ya Answer Key. test: server ka test map (header, questions, total_marks, language)
  static Future<Uint8List> buildTest(Map<String, dynamic> test, {required bool answerKey}) async {
    final lang = test['language'] == 'ur' ? 'ur' : 'en';
    return _render(buildTestHtml(test, lang, await _css(lang), answerKey: answerKey));
  }

  static String testFileName(Map<String, dynamic> test, bool answerKey) {
    final h = (test['header'] as Map?) ?? {};
    String clean(Object? v) => '${v ?? ''}'.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
    final parts = [answerKey ? 'answer-key' : 'test', 'grade${clean(h['grade'])}', clean(h['subject'])].where((x) => x.isNotEmpty);
    return '${parts.join('-')}.pdf';
  }

  static String fileName(Map<String, dynamic> header) {
    String clean(Object? v) => '${v ?? ''}'.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
    final parts = ['lesson-plan', 'grade${clean(header['grade'])}', clean(header['subject'])].where((s) => s.isNotEmpty);
    return '${parts.join('-')}.pdf';
  }

  /// Share / WhatsApp / Drive / Save
  static Future<void> share(Uint8List bytes, String name) => Printing.sharePdf(bytes: bytes, filename: name);

  /// Print dialog
  static Future<void> printPdf(Uint8List bytes, String name) => Printing.layoutPdf(name: name, onLayout: (_) async => bytes);
}
