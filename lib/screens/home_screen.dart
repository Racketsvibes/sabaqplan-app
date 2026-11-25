import 'package:flutter/material.dart';
import '../api.dart';
import 'lesson_form_screen.dart';
import 'plan_screen.dart';
import 'settings_screen.dart';
import 'tests_list_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _user;
  List<dynamic> _plans = [];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final u = await Api.instance.me();
      final p = await Api.instance.listPlans();
      if (!mounted) return;
      setState(() {
        _user = u;
        _plans = p;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    if (mounted) _load(); // wapas aane par credits aur list taza karo
  }

  @override
  Widget build(BuildContext context) {
    final credits = (_user?['credits'] as Map<String, dynamic>?) ?? {};
    final plansLeft = (credits['free_plans_left'] ?? 0) + (credits['bonus_credits'] ?? 0);
    return Scaffold(
      appBar: AppBar(
        title: Text(_user == null ? 'Teacher Planner' : 'Assalam o Alaikum, ${_user!['name']}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: () => _open(SettingsScreen(user: _user)),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_error != null)
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: ListTile(title: Text(_error!), trailing: TextButton(onPressed: _load, child: const Text('Retry'))),
              ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      const Text('Lesson Plan credits'), Text('$plansLeft', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ]),
                    const SizedBox(height: 6),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      const Text('Test credits'), Text('${credits['free_tests_left'] ?? 0}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ]),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _user == null ? null : () => _open(LessonFormScreen(defaultSchool: _user!['school'] ?? '', defaultLanguage: _user!['default_language'] ?? 'en')),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: const Text('Naya Lesson Plan'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => _open(const TestsListScreen()),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: const Text('Naya Test / My Tests'),
            ),
            const SizedBox(height: 20),
            Text('My Saved', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (_loading && _plans.isEmpty) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
            if (!_loading && _plans.isEmpty && _error == null) const Text('Abhi koi lesson plan save nahi hai.'),
            for (final p in _plans)
              Card(
                child: ListTile(
                  title: Text('${p['subject']} - Grade ${p['grade']}'),
                  subtitle: Text('${p['chapter']}  (${p['language'] == 'ur' ? 'اردو' : 'English'})'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _open(PlanScreen(planId: int.parse('${p['id']}'))),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
