import 'package:flutter/material.dart';
import '../api.dart';
import 'test_builder_screen.dart';
import 'test_screen.dart';

class TestsListScreen extends StatefulWidget {
  const TestsListScreen({super.key});
  @override
  State<TestsListScreen> createState() => _TestsListScreenState();
}

class _TestsListScreenState extends State<TestsListScreen> {
  List<dynamic> _tests = [];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final t = await Api.instance.listTests();
      if (mounted) setState(() => _tests = t);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    if (mounted) _load();
  }

  /// Test kisi lesson plan ke question bank se banta hai, is liye pehle plan chunein.
  Future<void> _newTest() async {
    List<dynamic> plans;
    try {
      plans = await Api.instance.listPlans();
    } on ApiException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }
    if (!mounted) return;
    if (plans.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pehle ek lesson plan banayen, test usi ke sawalon se banta hai.')));
      return;
    }
    final id = await showModalBottomSheet<int>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          const Padding(padding: EdgeInsets.all(16), child: Text('Kis lesson plan ka test banana hai?', style: TextStyle(fontWeight: FontWeight.bold))),
          for (final p in plans)
            ListTile(
              title: Text('${p['subject']} - Grade ${p['grade']}'),
              subtitle: Text('${p['chapter']}'),
              onTap: () => Navigator.pop(ctx, int.parse('${p['id']}')),
            ),
        ]),
      ),
    );
    if (id != null) _open(TestBuilderScreen(planId: id));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Tests')),
      floatingActionButton: FloatingActionButton.extended(onPressed: _newTest, icon: const Icon(Icons.add), label: const Text('Naya Test')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          if (_error != null) Text(_error!),
          if (_loading && _tests.isEmpty) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
          if (!_loading && _tests.isEmpty && _error == null) const Text('Abhi koi test nahi hai. "Naya Test" dabayen.'),
          for (final t in _tests)
            Card(
              child: ListTile(
                title: Text('${t['title']}'),
                subtitle: Text('${t['total_marks']} marks  (${t['language'] == 'ur' ? 'اردو' : 'English'})'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(TestScreen(testId: int.parse('${t['id']}'))),
              ),
            ),
          const SizedBox(height: 80),
        ]),
      ),
    );
  }
}
