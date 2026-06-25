import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

void main() {
  runApp(const MaestrAiPocApp());
}

class MaestrAiPocApp extends StatelessWidget {
  const MaestrAiPocApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF2563EB);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MaestrAI POC',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: seed, width: 1.5),
          ),
        ),
      ),
      home: const PocHomeScreen(),
    );
  }
}

class PocHomeScreen extends StatefulWidget {
  const PocHomeScreen({super.key});

  @override
  State<PocHomeScreen> createState() => _PocHomeScreenState();
}

class _PocHomeScreenState extends State<PocHomeScreen> {
  final _picker = ImagePicker();
  final _baseUrlController = TextEditingController(
    text: 'http://192.168.254.122:8000',
  );
  final _ocrTextController = TextEditingController(
    text: '#include <stdio.h>\n\nint main(void) {\n  printf("Hello World");\n  return 0;\n}',
  );
  final _stdinController = TextEditingController();

  File? _selectedImage;
  bool _isSubmitting = false;
  String? _error;
  Map<String, dynamic>? _result;

  @override
  void dispose() {
    _baseUrlController.dispose();
    _ocrTextController.dispose();
    _stdinController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 82,
      maxWidth: 1600,
    );

    if (picked == null) return;
    setState(() {
      _selectedImage = File(picked.path);
      _error = null;
    });
  }

  Future<void> _submit() async {
    final image = _selectedImage;
    final ocrText = _ocrTextController.text.trim();
    final baseUrl = _baseUrlController.text.trim().replaceAll(RegExp(r'/+$'), '');

    if (image == null) {
      setState(() => _error = 'Take or choose a handwritten-code photo first.');
      return;
    }
    if (ocrText.isEmpty) {
      setState(() => _error = 'Paste the temporary OCR output before running.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
      _result = null;
    });

    try {
      final uri = Uri.parse('$baseUrl/api/v1/submissions/handwritten');
      final request = http.MultipartRequest('POST', uri)
        ..fields['ocr_text'] = ocrText
        ..fields['stdin'] = _stdinController.text
        ..files.add(await http.MultipartFile.fromPath('image', image.path));

      final streamed = await request.send().timeout(const Duration(seconds: 45));
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode >= 400) {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }

      setState(() {
        _result = jsonDecode(response.body) as Map<String, dynamic>;
      });
    } catch (error) {
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final runner = _result?['runner'] as Map<String, dynamic>?;
    final status = runner?['status'] as Map<String, dynamic>?;
    final accepted = status?['description'] == 'Accepted';

    return Scaffold(
      appBar: AppBar(
        title: const Text('MaestrAI POC'),
        centerTitle: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _Section(
              title: 'Backend',
              child: TextField(
                controller: _baseUrlController,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'FastAPI base URL',
                  prefixIcon: Icon(Icons.link),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _Section(
              title: 'Handwritten Submission',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AspectRatio(
                    aspectRatio: 4 / 3,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: _selectedImage == null
                          ? const Center(
                              child: Icon(
                                Icons.document_scanner_outlined,
                                size: 48,
                                color: Color(0xFF64748B),
                              ),
                            )
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(_selectedImage!, fit: BoxFit.cover),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _isSubmitting
                              ? null
                              : () => _pickImage(ImageSource.camera),
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: const Text('Camera'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isSubmitting
                              ? null
                              : () => _pickImage(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Gallery'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _Section(
              title: 'OCR Output Simulation',
              child: TextField(
                controller: _ocrTextController,
                minLines: 8,
                maxLines: 14,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 14,
                  height: 1.35,
                ),
                decoration: const InputDecoration(
                  alignLabelWithHint: true,
                  labelText: 'Raw OCR text',
                ),
              ),
            ),
            const SizedBox(height: 16),
            _Section(
              title: 'Program Input',
              child: TextField(
                controller: _stdinController,
                minLines: 2,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'stdin',
                  prefixIcon: Icon(Icons.keyboard_alt_outlined),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _isSubmitting ? null : _submit,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.play_arrow_rounded),
              label: Text(_isSubmitting ? 'Running' : 'Run Through Code Runner'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              _StatusPanel(
                title: 'Error',
                tone: _Tone.error,
                child: Text(_error!),
              ),
            ],
            if (_result != null && runner != null) ...[
              const SizedBox(height: 16),
              _StatusPanel(
                title: accepted ? 'Accepted' : status?['description'] ?? 'Result',
                tone: accepted ? _Tone.success : _Tone.warning,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _KeyValue(label: 'Checker', value: '${_result?['correction_mode']}'),
                    _KeyValue(label: 'Status', value: '${status?['description']}'),
                    _KeyValue(label: 'Stdout', value: '${runner['stdout'] ?? ''}'),
                    _KeyValue(label: 'Compiler', value: '${runner['compile_output'] ?? ''}'),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _Section(
                title: 'Checker-Corrected Code',
                child: SelectableText(
                  '${_result?['corrected_code'] ?? _result?['recognized_code'] ?? ''}',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 14,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF0F172A),
              ),
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

enum _Tone { success, warning, error }

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({
    required this.title,
    required this.tone,
    required this.child,
  });

  final String title;
  final _Tone tone;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final color = switch (tone) {
      _Tone.success => const Color(0xFF047857),
      _Tone.warning => const Color(0xFFB45309),
      _Tone.error => const Color(0xFFB91C1C),
    };
    final background = switch (tone) {
      _Tone.success => const Color(0xFFECFDF5),
      _Tone.warning => const Color(0xFFFFFBEB),
      _Tone.error => const Color(0xFFFEF2F2),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _KeyValue extends StatelessWidget {
  const _KeyValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: const Color(0xFF475569),
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 2),
          SelectableText(
            value.isEmpty ? '-' : value,
            style: const TextStyle(
              color: Color(0xFF0F172A),
              fontFamily: 'monospace',
              fontSize: 13,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}
