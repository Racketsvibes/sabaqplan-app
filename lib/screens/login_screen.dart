import 'package:flutter/material.dart';
import '../api.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _register = false;
  bool _accepted = false;
  bool _loading = false;
  String? _error;
  final _name = TextEditingController();
  final _school = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _school.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _loading = true;
    });
    try {
      if (_register) {
        if (!_accepted) throw ApiException('Privacy Policy aur Terms se agree karna zaroori hai');
        await Api.instance.register(
          email: _email.text.trim(), password: _password.text, name: _name.text.trim(), school: _school.text.trim());
      } else {
        await Api.instance.login(_email.text.trim(), _password.text);
      }
      // Kamyabi par main.dart khud Home dikha deta hai
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Teacher Planner', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  const Text('Lesson plan aur test, sab ek jagah. 2 lesson plan aur 2 test free.'),
                  const SizedBox(height: 24),
                  if (_register) ...[
                    TextField(controller: _name, decoration: const InputDecoration(labelText: 'Aap ka naam', border: OutlineInputBorder())),
                    const SizedBox(height: 12),
                    TextField(controller: _school, decoration: const InputDecoration(labelText: 'School ka naam', border: OutlineInputBorder())),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      helperText: _register ? 'Kam az kam 8 characters' : null,
                      border: const OutlineInputBorder())),
                  if (_register)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _accepted,
                      onChanged: (v) => setState(() => _accepted = v ?? false),
                      title: const Text('Main Privacy Policy aur Terms se agree hun'),
                    ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _loading ? null : _submit,
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                    child: _loading
                        ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(_register ? 'Account banayen' : 'Login'),
                  ),
                  TextButton(
                    onPressed: _loading ? null : () => setState(() { _register = !_register; _error = null; }),
                    child: Text(_register ? 'Pehle se account hai? Login' : 'Naya account banayen'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
