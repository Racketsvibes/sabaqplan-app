import 'dart:async';
import 'package:flutter/material.dart';
import '../api.dart';
import 'plan_screen.dart';

/// Job ka status har 3 second mein poochta hai jab tak plan tayyar na ho.
class GeneratingScreen extends StatefulWidget {
  final int jobId;
  const GeneratingScreen({super.key, required this.jobId});
  @override
  State<GeneratingScreen> createState() => _GeneratingScreenState();
}

class _GeneratingScreenState extends State<GeneratingScreen> {
  Timer? _timer;
  int _tries = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _poll();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _poll() async {
    if (_error != null) return;
    _tries++;
    if (_tries > 60) {
      _fail('Bohat der ho gayi. Thori der baad My Saved check karein.');
      return;
    }
    try {
      final j = await Api.instance.job(widget.jobId);
      if (!mounted) return;
      if (j['status'] == 'done') {
        _timer?.cancel();
        final planId = int.parse('${(j['result'] as Map<String, dynamic>)['plan_id']}');
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => PlanScreen(planId: planId)));
      } else if (j['status'] == 'failed') {
        _fail(j['error']?.toString() ?? 'Plan nahi ban saka');
      }
    } on ApiException catch (e) {
      // Network ka chhota masla ho to agli baar dobara koshish hogi
      if (e.status != 0) _fail(e.message);
    }
  }

  void _fail(String msg) {
    _timer?.cancel();
    if (mounted) setState(() => _error = msg);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lesson Plan')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _error == null
              ? const Column(mainAxisSize: MainAxisSize.min, children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 20),
                  Text('Lesson plan ban raha hai...'),
                ])
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_error!, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Wapas')),
                ]),
        ),
      ),
    );
  }
}
