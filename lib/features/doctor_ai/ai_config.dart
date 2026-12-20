import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AiConfig {
  const AiConfig({this.endpoint = '', this.model = 'medgemma'});
  final String endpoint;
  final String model;

  AiConfig copyWith({String? endpoint, String? model}) =>
      AiConfig(endpoint: endpoint ?? this.endpoint, model: model ?? this.model);
}

const aiEndpointKey = 'ai.endpoint';
const aiModelKey = 'ai.model';

class AiConfigNotifier extends Notifier<AiConfig> {
  @override
  AiConfig build() {
    _load();
    return const AiConfig();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final next = AiConfig(
      endpoint: prefs.getString(aiEndpointKey) ?? '',
      model: prefs.getString(aiModelKey) ?? 'medgemma',
    );
    if (!ref.mounted) return;
    state = next;
  }

  Future<void> save(String endpoint, String model) async {
    final e = endpoint.trim().replaceAll(RegExp(r'/+$'), '');
    final m = model.trim().isEmpty ? 'medgemma' : model.trim();
    state = AiConfig(endpoint: e, model: m);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(aiEndpointKey, e);
    await prefs.setString(aiModelKey, m);
  }
}

final aiConfigProvider =
    NotifierProvider<AiConfigNotifier, AiConfig>(AiConfigNotifier.new);
