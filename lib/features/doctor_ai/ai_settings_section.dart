import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../ui/tokens.dart';
import 'ai_client.dart';
import 'ai_config.dart';
import 'ai_consent.dart';
import 'ai_consent_sheet.dart';
import 'doctor_ai_text.dart';

class AiSettingsSection extends ConsumerStatefulWidget {
  const AiSettingsSection({super.key, this.showConsent = true});

  /// Settings shows the consent switch under Privacy instead.
  final bool showConsent;

  @override
  ConsumerState<AiSettingsSection> createState() => _AiSettingsSectionState();
}

class _AiSettingsSectionState extends ConsumerState<AiSettingsSection> {
  late final TextEditingController _endpoint;
  late final TextEditingController _model;
  late final TextEditingController _key;
  bool _showKey = false;
  String? _status;
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    final cfg = ref.read(aiConfigProvider);
    _endpoint = TextEditingController(text: cfg.endpoint);
    _model = TextEditingController(text: cfg.model);
    _key = TextEditingController(text: cfg.apiKey);
  }

  @override
  void dispose() {
    _endpoint.dispose();
    _model.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await ref
        .read(aiConfigProvider.notifier)
        .save(_endpoint.text, _model.text, apiKey: _key.text);
    if (!mounted) return;
    setState(() => _status = context.l10n.doctorAiSaved);
  }

  Future<void> _removeKey() async {
    await ref.read(aiConfigProvider.notifier).removeKey();
    if (!mounted) return;
    _key.clear();
    setState(() => _status = context.l10n.doctorAiKeyRemoved);
  }

  Future<void> _setConsent(bool on) async {
    if (on) {
      final endpoint = _endpoint.text.trim().isEmpty
          ? defaultAiEndpoint
          : _endpoint.text.trim();
      await showAiConsentSheet(context, ref, endpoint);
      return;
    }
    await ref.read(aiConsentProvider.notifier).withdraw();
    if (!mounted) return;
    setState(() => _status = context.l10n.doctorAiConsentWithdrawn);
  }

  Future<void> _test() async {
    final s = context.l10n;
    final endpoint = _endpoint.text.trim();
    if (endpoint.isEmpty ||
        (isOpenRouter(endpoint) && _key.text.trim().isEmpty)) {
      setState(() => _status = s.doctorAiNotConfigured);
      return;
    }
    setState(() {
      _testing = true;
      _status = null;
    });
    String result;
    try {
      final model = _model.text.trim().isEmpty
          ? defaultAiModel
          : _model.text.trim();
      final client = OpenAiCompatibleClient(
        endpoint,
        model,
        ref.read(httpClientProvider),
        apiKey: _key.text,
      );
      await client.chat(const [ChatMessage('user', 'ping')]).toList();
      result = s.doctorAiConnectionOk;
    } on AiException catch (e) {
      result = AiException.friendly.contains(e.message)
          ? s.doctorAiErrorFor(e.message)
          : s.doctorAiConnectionFailed;
    } catch (_) {
      result = s.doctorAiConnectionFailed;
    }
    if (!mounted) return;
    setState(() {
      _testing = false;
      _status = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final c = MuiedColors.of(context);
    final consentAt = ref.watch(aiConsentProvider);
    InputDecoration deco(String label, [String? hint]) => InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: c.surfaceMuted,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.control),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.control),
        borderSide: BorderSide.none,
      ),
    );
    final btnShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Radii.control),
    );
    final btnText = MuiedType.label.copyWith(fontWeight: FontWeight.w600);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _key,
          obscureText: !_showKey,
          autocorrect: false,
          enableSuggestions: false,
          textDirection: TextDirection.ltr,
          decoration: deco(s.doctorAiApiKey, 'sk-or-v1-...').copyWith(
            suffixIcon: IconButton(
              tooltip: _showKey ? s.doctorAiHideKey : s.doctorAiShowKey,
              icon: Icon(
                _showKey
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
              onPressed: () => setState(() => _showKey = !_showKey),
            ),
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            style: TextButton.styleFrom(
              foregroundColor: c.danger,
              minimumSize: const Size(0, 36),
              padding: EdgeInsets.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: btnText,
            ),
            onPressed: _removeKey,
            child: Text(s.doctorAiRemoveKey),
          ),
        ),
        Material(
          type: MaterialType.transparency,
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.zero,
              title: Text(
                s.doctorAiAdvanced,
                style: MuiedType.label.copyWith(
                  color: c.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    s.doctorAiAdvancedHint,
                    style: MuiedType.label.copyWith(color: c.inkMuted),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _endpoint,
                  keyboardType: TextInputType.url,
                  textDirection: TextDirection.ltr,
                  decoration: deco(s.doctorAiEndpoint, defaultAiEndpoint),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _model,
                  textDirection: TextDirection.ltr,
                  decoration: deco(s.doctorAiModel),
                ),
              ],
            ),
          ),
        ),
        if (widget.showConsent)
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                s.doctorAiConsentSetting,
                style: MuiedType.label.copyWith(
                  color: c.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                consentAt == null
                    ? s.doctorAiConsentNotGiven
                    : s.doctorAiConsentGivenOn(consentAt),
                style: MuiedType.label.copyWith(color: c.inkMuted),
              ),
              value: consentAt != null,
              onChanged: _setConsent,
            ),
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
                textStyle: btnText,
              ),
              onPressed: _save,
              child: Text(s.doctorAiSave),
            ),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 40),
                shape: btnShape,
                side: BorderSide(color: c.line),
                textStyle: btnText,
              ),
              onPressed: _testing ? null : _test,
              child: Text(s.doctorAiTestConnection),
            ),
          ],
        ),
        if (_testing)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: LinearProgressIndicator(),
          ),
        if (_status != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_status!),
          ),
      ],
    );
  }
}
