import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

const defaultAiEndpoint = 'https://openrouter.ai/api';
const defaultAiModel = 'openrouter/free';

bool isOpenRouter(String endpoint) {
  final host = Uri.tryParse(endpoint.trim())?.host.toLowerCase() ?? '';
  return host == 'openrouter.ai' || host.endsWith('.openrouter.ai');
}

/// The API key may go only to OpenRouter over HTTPS. Never to plain HTTP or
/// to a custom endpoint, so a LAN server cannot read it.
bool canSendApiKey(String endpoint) {
  final uri = Uri.tryParse(endpoint.trim());
  return uri != null && uri.scheme == 'https' && isOpenRouter(endpoint);
}

class AiConfig {
  const AiConfig({
    this.endpoint = defaultAiEndpoint,
    this.model = defaultAiModel,
    this.apiKey = '',
  });
  final String endpoint;
  final String model;
  final String apiKey;

  /// Ready to chat: an endpoint, plus a key when the host is OpenRouter.
  bool get isConfigured {
    if (endpoint.trim().isEmpty) return false;
    return apiKey.trim().isNotEmpty || !isOpenRouter(endpoint);
  }

  AiConfig copyWith({String? endpoint, String? model, String? apiKey}) =>
      AiConfig(
        endpoint: endpoint ?? this.endpoint,
        model: model ?? this.model,
        apiKey: apiKey ?? this.apiKey,
      );
}

const aiEndpointKey = 'ai.endpoint';
const aiModelKey = 'ai.model';
const aiApiKeyKey = 'ai.apiKey';

/// Seam over the platform secret store so tests can swap it.
abstract class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecretStore implements SecretStore {
  const FlutterSecretStore();
  static const _s = FlutterSecureStorage();

  @override
  Future<String?> read(String key) => _s.read(key: key);
  @override
  Future<void> write(String key, String value) =>
      _s.write(key: key, value: value);
  @override
  Future<void> delete(String key) => _s.delete(key: key);
}

final secretStoreProvider = Provider<SecretStore>(
  (ref) => const FlutterSecretStore(),
);

class AiConfigNotifier extends Notifier<AiConfig> {
  Future<void> _loading = Future.value();

  @override
  AiConfig build() {
    _loading = _load();
    return const AiConfig();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    String key = '';
    try {
      key = await ref.read(secretStoreProvider).read(aiApiKeyKey) ?? '';
    } catch (_) {}
    if (!ref.mounted) return;
    state = AiConfig(
      endpoint: prefs.getString(aiEndpointKey) ?? defaultAiEndpoint,
      model: prefs.getString(aiModelKey) ?? defaultAiModel,
      apiKey: key,
    );
  }

  Future<void> save(String endpoint, String model, {String? apiKey}) async {
    await _loading;
    final e = endpoint.trim().replaceAll(RegExp(r'/+$'), '');
    final m = model.trim().isEmpty ? defaultAiModel : model.trim();
    final k = (apiKey ?? state.apiKey).trim();
    state = AiConfig(endpoint: e, model: m, apiKey: k);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(aiEndpointKey, e);
    await prefs.setString(aiModelKey, m);
    final store = ref.read(secretStoreProvider);
    if (k.isEmpty) {
      await store.delete(aiApiKeyKey);
    } else {
      await store.write(aiApiKeyKey, k);
    }
  }

  Future<void> removeKey() async {
    await _loading;
    state = state.copyWith(apiKey: '');
    await ref.read(secretStoreProvider).delete(aiApiKeyKey);
  }
}

final aiConfigProvider = NotifierProvider<AiConfigNotifier, AiConfig>(
  AiConfigNotifier.new,
);
