import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ai_config.dart';

const privacyPolicyUrl = 'https://ismaher.github.io/muied/privacy/';
const aiConsentKey = 'ai.consentAt';

/// True when [host] is the user's own machine or local network, such as an
/// Ollama server on a laptop. Those endpoints skip the consent sheet.
bool isLocalHost(String host) {
  final h = host.toLowerCase();
  if (h.isEmpty) return false;
  if (h == 'localhost' || h == '::1' || h == '[::1]') return true;
  if (h.endsWith('.local') || h.endsWith('.lan') || h.endsWith('.home.arpa')) {
    return true;
  }
  final ip = RegExp(r'^(\d{1,3})\.(\d{1,3})\.\d{1,3}\.\d{1,3}$').firstMatch(h);
  if (ip != null) {
    final a = int.parse(ip.group(1)!), b = int.parse(ip.group(2)!);
    return a == 127 ||
        a == 10 ||
        (a == 192 && b == 168) ||
        (a == 172 && b >= 16 && b <= 31) ||
        (a == 169 && b == 254);
  }
  // A bare name with no dot (http://mybox:11434) only resolves on a LAN.
  return !h.contains('.') && !h.contains(':');
}

/// Questions to this endpoint leave the user's own network, so ask first.
bool needsAiConsent(String endpoint) {
  final uri = Uri.tryParse(endpoint.trim());
  if (uri == null || uri.host.isEmpty) return true;
  return !isLocalHost(uri.host);
}

/// The name shown in the consent sheet: "OpenRouter" or the endpoint's host.
String aiServiceName(String endpoint) {
  if (isOpenRouter(endpoint)) return 'OpenRouter';
  final host = Uri.tryParse(endpoint.trim())?.host ?? '';
  return host.isEmpty ? endpoint.trim() : host;
}

/// When the user agreed to send questions to a hosted AI service, else null.
class AiConsentNotifier extends Notifier<DateTime?> {
  Future<void> _loading = Future.value();

  @override
  DateTime? build() {
    _loading = _load();
    return null;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(aiConsentKey);
    if (!ref.mounted) return;
    state = raw == null ? null : DateTime.tryParse(raw);
  }

  /// The stored consent date, after prefs have loaded.
  Future<DateTime?> current() async {
    await _loading;
    return state;
  }

  Future<void> agree([DateTime? at]) async {
    await _loading;
    final when = at ?? DateTime.now();
    state = when;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(aiConsentKey, when.toIso8601String());
  }

  Future<void> withdraw() async {
    await _loading;
    state = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(aiConsentKey);
  }
}

final aiConsentProvider = NotifierProvider<AiConsentNotifier, DateTime?>(
  AiConsentNotifier.new,
);
