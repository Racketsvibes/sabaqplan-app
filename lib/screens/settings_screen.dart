import 'package:flutter/material.dart';
import '../api.dart';

class SettingsScreen extends StatefulWidget {
  final Map<String, dynamic>? user;
  const SettingsScreen({super.key, this.user});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _name = TextEditingController(text: widget.user?['name']?.toString() ?? '');
  late final TextEditingController _school = TextEditingController(text: widget.user?['school']?.toString() ?? '');
  late String _lang = widget.user?['default_language']?.toString() ?? 'en';
  List<dynamic> _devices = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadDevices();
  }

  @override
  void dispose() {
    _name.dispose();
    _school.dispose();
    super.dispose();
  }

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _loadDevices() async {
    try {
      final d = await Api.instance.devices();
      if (mounted) setState(() => _devices = d);
    } on ApiException catch (_) {}
  }

  Future<void> _saveProfile() async {
    setState(() => _saving = true);
    try {
      await Api.instance.updateMe(name: _name.text.trim(), school: _school.text.trim(), language: _lang);
      _snack('Profile save ho gaya');
    } on ApiException catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _removeDevice(int id) async {
    try {
      await Api.instance.removeDevice(id);
      await _loadDevices();
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _deleteAccount() async {
    final pass = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Account delete karein?'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Aap ke tamam lesson plans aur data hamesha ke liye delete ho jayenge. Ye wapas nahi ho sakta.'),
          TextField(controller: pass, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Api.instance.deleteAccount(pass.text);
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Profile', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Naam', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _school, decoration: const InputDecoration(labelText: 'School', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [ButtonSegment(value: 'en', label: Text('English')), ButtonSegment(value: 'ur', label: Text('اردو'))],
            selected: {_lang},
            onSelectionChanged: (s) => setState(() => _lang = s.first),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: _saving ? null : _saveProfile, child: const Text('Profile save karein')),
          const Divider(height: 40),
          Text('Logged-in devices (max 2)', style: Theme.of(context).textTheme.titleMedium),
          for (final d in _devices)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${d['device_name'] == '' ? 'Device' : d['device_name']}${d['current'] == true ? ' (ye device)' : ''}'),
              subtitle: Text('Aakhri istemal: ${d['last_seen']} UTC'),
              trailing: d['current'] == true
                  ? null
                  : IconButton(icon: const Icon(Icons.logout), tooltip: 'Logout', onPressed: () => _removeDevice(int.parse('${d['id']}'))),
            ),
          const Divider(height: 40),
          OutlinedButton(onPressed: () => Api.instance.logout(), child: const Text('Logout')),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _deleteAccount,
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Account delete karein'),
          ),
        ],
      ),
    );
  }
}
