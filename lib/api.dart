import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'config.dart';

class ApiException implements Exception {
  final String message;
  final int status;
  ApiException(this.message, [this.status = 0]);
  @override
  String toString() => message;
}

/// Server se baat karne wali class. Token aur device id secure storage mein.
class Api {
  Api._();
  static final Api instance = Api._();

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  String? _token;
  String _deviceId = '';
  final ValueNotifier<bool> loggedIn = ValueNotifier<bool>(false);

  Future<void> init() async {
    _token = await _storage.read(key: 'token');
    final id = await _storage.read(key: 'device_id');
    if (id == null || id.isEmpty) {
      final r = Random.secure();
      _deviceId = List.generate(24, (_) => r.nextInt(16).toRadixString(16)).join();
      await _storage.write(key: 'device_id', value: _deviceId);
    } else {
      _deviceId = id;
    }
    loggedIn.value = _token != null;
  }

  Future<void> _setToken(String? t) async {
    _token = t;
    if (t == null) {
      await _storage.delete(key: 'token');
    } else {
      await _storage.write(key: 'token', value: t);
    }
    loggedIn.value = t != null;
  }

  Future<Map<String, dynamic>> _call(String method, String path, {Map<String, dynamic>? body, int timeoutSeconds = 40}) async {
    final req = http.Request(method, Uri.parse('$kApiBase$path'));
    req.headers['Content-Type'] = 'application/json; charset=utf-8';
    if (_token != null) req.headers['Authorization'] = 'Bearer $_token';
    if (body != null) req.body = jsonEncode(body);

    http.Response res;
    try {
      final streamed = await req.send().timeout(Duration(seconds: timeoutSeconds));
      res = await http.Response.fromStream(streamed);
    } catch (_) {
      throw ApiException('Internet ya server ka masla. Dobara koshish karein.');
    }

    return _parse(res);
  }

  /// Server ka jawab samajhta hai; 401 par session khatam, error par ApiException.
  Future<Map<String, dynamic>> _parse(http.Response res) async {
    Map<String, dynamic> data;
    try {
      data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('Server se ghalat jawab aaya (${res.statusCode})', res.statusCode);
    }
    if (res.statusCode == 401 && _token != null) {
      await _setToken(null); // session khatam -> login screen
    }
    if (res.statusCode >= 400 || data['ok'] != true) {
      throw ApiException(data['error']?.toString() ?? 'Koi masla aa gaya', res.statusCode);
    }
    return data;
  }

  // ---- Auth ----
  Future<void> register({required String email, required String password, required String name, required String school}) async {
    final d = await _call('POST', '/auth/register', body: {
      'email': email, 'password': password, 'name': name, 'school': school,
      'device_id': _deviceId, 'device_name': 'Android', 'accepted_terms': true,
    });
    await _setToken(d['token'] as String);
  }

  Future<void> login(String email, String password) async {
    final d = await _call('POST', '/auth/login', body: {
      'email': email, 'password': password, 'device_id': _deviceId, 'device_name': 'Android',
    });
    await _setToken(d['token'] as String);
  }

  Future<void> logout() async {
    try {
      await _call('POST', '/auth/logout');
    } catch (_) {}
    await _setToken(null);
  }

  Future<void> deleteAccount(String password) async {
    await _call('POST', '/auth/delete-account', body: {'password': password});
    await _setToken(null);
  }

  // ---- Profile / devices ----
  Future<Map<String, dynamic>> me() async => (await _call('GET', '/me'))['user'] as Map<String, dynamic>;

  Future<Map<String, dynamic>> updateMe({String? name, String? school, String? language}) async {
    final d = await _call('PUT', '/me', body: {
      if (name != null) 'name': name,
      if (school != null) 'school': school,
      if (language != null) 'default_language': language,
    });
    return d['user'] as Map<String, dynamic>;
  }

  Future<List<dynamic>> devices() async => (await _call('GET', '/devices'))['devices'] as List<dynamic>;
  Future<void> removeDevice(int id) async => _call('DELETE', '/devices/$id');

  // ---- Lesson plans ----
  // prompt optional hai; khali ho to bheja hi nahi jata. Generate call ka
  // timeout 120s hai (server 202 job_id bhejta hai, phir bhi slow network par
  // 40s kam par sakta tha — yehi user ko "server error" dikha raha tha).
  Future<int> generatePlan({required String school, required int grade, required String subject, required String chapter, required String language, String prompt = ''}) async {
    final d = await _call('POST', '/lesson-plans/generate', timeoutSeconds: 120, body: {
      'school': school, 'grade': grade, 'subject': subject, 'chapter': chapter, 'language': language,
      if (prompt.trim().isNotEmpty) 'prompt': prompt.trim(),
    });
    return (d['job_id'] as num).toInt();
  }

  /// Book ki tasveeron se plan (multipart upload). Server tasveer process hone ke baad delete kar deta hai.
  Future<int> generatePlanFromPhoto({
    required String school, required int grade, required String subject, required String chapter, required String language,
    required bool includeExamples, required List<String> imagePaths, String prompt = '',
  }) async {
    final req = http.MultipartRequest('POST', Uri.parse('$kApiBase/lesson-plans/generate-from-photo'));
    if (_token != null) req.headers['Authorization'] = 'Bearer $_token';
    req.fields.addAll({
      'school': school, 'grade': '$grade', 'subject': subject, 'chapter': chapter, 'language': language,
      'include_examples': includeExamples ? '1' : '0', 'declaration': '1',
      if (prompt.trim().isNotEmpty) 'prompt': prompt.trim(),
    });
    for (final p in imagePaths) {
      req.files.add(await http.MultipartFile.fromPath('images[]', p));
    }
    http.Response res;
    try {
      final streamed = await req.send().timeout(const Duration(seconds: 120));
      res = await http.Response.fromStream(streamed);
    } catch (_) {
      throw ApiException('Internet ya server ka masla. Tasveerain dobara bhejein.');
    }
    final d = await _parse(res);
    return (d['job_id'] as num).toInt();
  }

  Future<Map<String, dynamic>> job(int id) async => (await _call('GET', '/jobs/$id'))['job'] as Map<String, dynamic>;
  Future<List<dynamic>> listPlans() async => (await _call('GET', '/lesson-plans'))['plans'] as List<dynamic>;
  Future<Map<String, dynamic>> getPlan(int id) async => (await _call('GET', '/lesson-plans/$id'))['plan'] as Map<String, dynamic>;
  Future<void> updatePlan(int id, Map<String, dynamic> content) async => _call('PUT', '/lesson-plans/$id', body: {'content': content});
  Future<void> deletePlan(int id) async => _call('DELETE', '/lesson-plans/$id');

  // ---- Question bank / tests ----
  Future<List<Map<String, dynamic>>> questionBank(int planId) async {
    final d = await _call('GET', '/question-bank?plan_id=$planId');
    return (d['questions'] as List<dynamic>).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> addQuestion(int planId, Map<String, dynamic> q) async => _call('POST', '/question-bank', body: {...q, 'plan_id': planId});
  Future<void> updateQuestion(int id, Map<String, dynamic> q) async => _call('PUT', '/question-bank/$id', body: q);
  Future<int> moreQuestions(int planId, String type, int count) async {
    final d = await _call('POST', '/question-bank/more', body: {'plan_id': planId, 'type': type, 'count': count});
    return (d['added'] as num).toInt();
  }

  Future<Map<String, dynamic>> createTest(Map<String, dynamic> body) async => (await _call('POST', '/tests', body: body))['test'] as Map<String, dynamic>;
  Future<List<dynamic>> listTests() async => (await _call('GET', '/tests'))['tests'] as List<dynamic>;
  Future<Map<String, dynamic>> getTest(int id) async => (await _call('GET', '/tests/$id'))['test'] as Map<String, dynamic>;
  Future<Map<String, dynamic>> updateTest(int id, Map<String, dynamic> body) async => (await _call('PUT', '/tests/$id', body: body))['test'] as Map<String, dynamic>;
  Future<void> deleteTest(int id) async => _call('DELETE', '/tests/$id');
}
