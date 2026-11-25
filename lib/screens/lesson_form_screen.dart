import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../api.dart';
import 'generating_screen.dart';

const List<String> kSubjects = ['English', 'Urdu', 'Mathematics', 'Science', 'Social Studies', 'Islamiyat', 'General Knowledge'];
const int kMaxPhotos = 4;

class LessonFormScreen extends StatefulWidget {
  final String defaultSchool;
  final String defaultLanguage;
  const LessonFormScreen({super.key, required this.defaultSchool, required this.defaultLanguage});
  @override
  State<LessonFormScreen> createState() => _LessonFormScreenState();
}

class _LessonFormScreenState extends State<LessonFormScreen> {
  late final TextEditingController _school = TextEditingController(text: widget.defaultSchool);
  final _chapter = TextEditingController();
  final _prompt = TextEditingController(); // optional: teacher ki extra hidayat AI ke liye
  final ImagePicker _picker = ImagePicker();
  int _grade = 1;
  String _subject = kSubjects[3];
  late String _lang = widget.defaultLanguage;
  bool _busy = false;
  String? _error;

  // Photo mode
  bool _photoMode = false;
  final List<XFile> _images = [];
  bool _includeExamples = true;
  bool _declared = false;

  @override
  void dispose() {
    _school.dispose();
    _chapter.dispose();
    _prompt.dispose();
    super.dispose();
  }

  // maxWidth/imageQuality se tasveer chhoti (aam taur par 1 MB se kam) ho jati hai, upload tez hota hai
  Future<void> _pickCamera() async {
    if (_images.length >= kMaxPhotos) return;
    final x = await _picker.pickImage(source: ImageSource.camera, maxWidth: 1600, imageQuality: 80);
    if (x != null && mounted) setState(() => _images.add(x));
  }

  Future<void> _pickGallery() async {
    final xs = await _picker.pickMultiImage(maxWidth: 1600, imageQuality: 80);
    if (!mounted || xs.isEmpty) return;
    setState(() {
      _images.addAll(xs);
      if (_images.length > kMaxPhotos) _images.removeRange(kMaxPhotos, _images.length);
    });
  }

  Future<void> _generate() async {
    if (_chapter.text.trim().isEmpty) {
      setState(() => _error = 'Chapter number, naam ya topic likhein');
      return;
    }
    if (_photoMode) {
      if (_images.isEmpty) {
        setState(() => _error = 'Kam az kam ek tasveer lagayen');
        return;
      }
      if (!_declared) {
        setState(() => _error = 'Declaration par tick lagana zaroori hai');
        return;
      }
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final jobId = _photoMode
          ? await Api.instance.generatePlanFromPhoto(
              school: _school.text.trim(), grade: _grade, subject: _subject, chapter: _chapter.text.trim(), language: _lang,
              includeExamples: _includeExamples, imagePaths: _images.map((x) => x.path).toList(), prompt: _prompt.text)
          : await Api.instance.generatePlan(
              school: _school.text.trim(), grade: _grade, subject: _subject, chapter: _chapter.text.trim(), language: _lang,
              prompt: _prompt.text);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => GeneratingScreen(jobId: jobId)));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message); // credits khatam hon to yahan message aata hai
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _photoSection() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _images.length >= kMaxPhotos ? null : _pickCamera,
            icon: const Icon(Icons.photo_camera),
            label: const Text('Camera'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _images.length >= kMaxPhotos ? null : _pickGallery,
            icon: const Icon(Icons.photo_library),
            label: const Text('Gallery'),
          ),
        ),
      ]),
      const SizedBox(height: 4),
      Text('${_images.length} / $kMaxPhotos tasveerain. Saaf, seedhi aur roshni mein tasveer lein.', style: const TextStyle(fontSize: 12)),
      if (_images.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < _images.length; i++)
              Stack(children: [
                ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(File(_images[i].path), width: 90, height: 90, fit: BoxFit.cover)),
                Positioned(
                  top: 0,
                  right: 0,
                  child: InkWell(
                    onTap: () => setState(() => _images.removeAt(i)),
                    child: const CircleAvatar(radius: 12, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 14, color: Colors.white)),
                  ),
                ),
              ]),
          ]),
        ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        value: _includeExamples,
        onChanged: (v) => setState(() => _includeExamples = v ?? true),
        title: const Text('Book ke examples shamil karein'),
      ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        value: _declared,
        onChanged: (v) => setState(() => _declared = v ?? false),
        title: const Text('Main ye content apne tadreesi istemal ke liye upload kar raha/rahi hun'),
      ),
      const Text(
        'Tasveerain process hone ke baad server se delete ho jati hain. Is tarah bana plan sirf aap ke account mein rehta hai, kisi aur teacher ko nahi dikhta.',
        style: TextStyle(fontSize: 12),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Naya Lesson Plan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(controller: _school, decoration: const InputDecoration(labelText: 'School', border: OutlineInputBorder())),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                value: _grade,
                decoration: const InputDecoration(labelText: 'Grade', border: OutlineInputBorder()),
                items: [for (var g = 1; g <= 5; g++) DropdownMenuItem(value: g, child: Text('Grade $g'))],
                onChanged: (v) => setState(() => _grade = v ?? 1),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _subject,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Subject', border: OutlineInputBorder()),
                items: [for (final s in kSubjects) DropdownMenuItem(value: s, child: Text(s))],
                onChanged: (v) => setState(() => _subject = v ?? _subject),
              ),
            ),
          ]),
          const SizedBox(height: 14),
          const Text('Language'),
          const SizedBox(height: 6),
          SegmentedButton<String>(
            segments: const [ButtonSegment(value: 'en', label: Text('English')), ButtonSegment(value: 'ur', label: Text('اردو'))],
            selected: {_lang},
            onSelectionChanged: (s) => setState(() => _lang = s.first),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _chapter,
            decoration: const InputDecoration(labelText: 'Chapter # / Chapter ka naam / Topic', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _prompt,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Prompt (optional) / اضافی ہدایات (اختیاری)',
              hintText: 'e.g. make activities group-based, use simple words',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          const Text('Source'),
          const SizedBox(height: 6),
          SegmentedButton<bool>(
            segments: const [ButtonSegment(value: false, label: Text('Curriculum se')), ButtonSegment(value: true, label: Text('Book ki photo se'))],
            selected: {_photoMode},
            onSelectionChanged: (s) => setState(() => _photoMode = s.first),
          ),
          const SizedBox(height: 8),
          if (_photoMode) _photoSection(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : _generate,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            child: _busy
                ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(_photoMode ? 'Photo se Plan aur Sawal banayen' : 'Lesson Plan banayen'),
          ),
        ],
      ),
    );
  }
}
