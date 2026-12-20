import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/tokens.dart';
import 'ai_client.dart';
import 'ai_config.dart';
import 'doctor_ai_strings.dart';

class AiSettingsSection extends ConsumerStatefulWidget {
  const AiSettingsSection({super.key});

  @override
  ConsumerState<AiSettingsSection> createState() => _AiSettingsSectionState();
}

class _AiSettingsSectionState extends ConsumerState<AiSettingsSection> {
  late final TextEditingController _endpoint;
  late final TextEditingController _model;
  String? _status;
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    final cfg = ref.read(aiConfigProvider);
    _endpoint = TextEditingController(text: cfg.endpoint);
    _model = TextEditingController(text: cfg.model);
  }

  @override
  void dispose() {
    _endpoint.dispose();
    _model.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await ref.read(aiConfigProvider.notifier).save(_endpoint.text, _model.text);
    if (!mounted) return;
    setState(() => _status = DoctorAiStrings.of(context).saved);
  }

  Future<void> _test() async {
    final s = DoctorAiStrings.of(context);
    final endpoint = _endpoint.text.trim();
    if (endpoint.isEmpty) {
      setState(() => _status = s.notConfigured);
      return;
    }
    setState(() {
      _testing = true;
      _status = null;
    });
    String result;
    try {
      final model = _model.text.trim().isEmpty ? 'medgemma' : _model.text.trim();
      final client =
          OpenAiCompatibleClient(endpoint, model, ref.read(httpClientProvider));
      await client.chat(const [ChatMessage('user', 'ping')]).toList();
      result = s.connectionOk;
    } catch (_) {
      result = s.connectionFailed;
    }
    if (!mounted) return;
    setState(() {
      _testing = false;
      _status = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = DoctorAiStrings.of(context);
    final c = MuiedColors.of(context);
    InputDecoration deco(String label, [String? hint]) => InputDecoration(
          labelText: label,
          hintText: hint,
          filled: true,
          fillColor: c.surfaceMuted,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(Radii.control),
              borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(Radii.control),
              borderSide: BorderSide.none),
        );
    final btnShape = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.control));
    final btnText = MuiedType.label.copyWith(fontWeight: FontWeight.w600);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(s.endpoint,
            style: MuiedType.label
                .copyWith(color: c.ink, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextField(
          controller: _endpoint,
          keyboardType: TextInputType.url,
          textDirection: TextDirection.ltr,
          decoration: deco(s.endpoint, 'http://10.0.2.2:11434'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _model,
          textDirection: TextDirection.ltr,
          decoration: deco(s.model),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    shape: btnShape,
                    textStyle: btnText),
                onPressed: _save,
                child: Text(s.save)),
            OutlinedButton(
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    shape: btnShape,
                    side: BorderSide(color: c.line),
                    textStyle: btnText),
                onPressed: _testing ? null : _test,
                child: Text(s.testConnection)),
          ],
        ),
        if (_testing)
          const Padding(
              padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator()),
        if (_status != null)
          Padding(
              padding: const EdgeInsets.only(top: 8), child: Text(_status!)),
      ],
    );
  }
}
