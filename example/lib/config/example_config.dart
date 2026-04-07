import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// example アプリの設定値
class ExampleConfig {
  const ExampleConfig({
    this.clientId = '',
    this.redirectUri = '',
    this.authBaseUrl = 'https://devwill.net',
    this.authorizePath = '/oauth/authorize',
    this.apiBaseUrl = 'https://api.devwill.net',
    this.backendBaseUrl = '',
    this.callbackPath = '/api/auth/willid/callback',
    this.useBackendFlow = false,
  });

  final String clientId;
  final String redirectUri;
  final String authBaseUrl;
  final String authorizePath;
  final String apiBaseUrl;
  final String backendBaseUrl;
  final String callbackPath;
  final bool useBackendFlow;

  bool get isConfigured => clientId.isNotEmpty && redirectUri.isNotEmpty;
  bool get isBackendConfigured => isConfigured && backendBaseUrl.isNotEmpty;

  ExampleConfig copyWith({
    String? clientId,
    String? redirectUri,
    String? authBaseUrl,
    String? authorizePath,
    String? apiBaseUrl,
    String? backendBaseUrl,
    String? callbackPath,
    bool? useBackendFlow,
  }) {
    return ExampleConfig(
      clientId: clientId ?? this.clientId,
      redirectUri: redirectUri ?? this.redirectUri,
      authBaseUrl: authBaseUrl ?? this.authBaseUrl,
      authorizePath: authorizePath ?? this.authorizePath,
      apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
      backendBaseUrl: backendBaseUrl ?? this.backendBaseUrl,
      callbackPath: callbackPath ?? this.callbackPath,
      useBackendFlow: useBackendFlow ?? this.useBackendFlow,
    );
  }
}

/// SharedPreferences ベースの設定永続化
class ExampleConfigStore {
  static const _prefix = 'example_config_';

  static Future<ExampleConfig> load() async {
    final prefs = await SharedPreferences.getInstance();
    return ExampleConfig(
      clientId: prefs.getString('${_prefix}clientId') ?? '',
      redirectUri: prefs.getString('${_prefix}redirectUri') ?? '',
      authBaseUrl:
          prefs.getString('${_prefix}authBaseUrl') ?? 'https://devwill.net',
      authorizePath:
          prefs.getString('${_prefix}authorizePath') ?? '/oauth/authorize',
      apiBaseUrl:
          prefs.getString('${_prefix}apiBaseUrl') ?? 'https://api.devwill.net',
      backendBaseUrl: prefs.getString('${_prefix}backendBaseUrl') ?? '',
      callbackPath: prefs.getString('${_prefix}callbackPath') ??
          '/api/auth/willid/callback',
      useBackendFlow: prefs.getBool('${_prefix}useBackendFlow') ?? false,
    );
  }

  static Future<void> save(ExampleConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.setString('${_prefix}clientId', config.clientId),
      prefs.setString('${_prefix}redirectUri', config.redirectUri),
      prefs.setString('${_prefix}authBaseUrl', config.authBaseUrl),
      prefs.setString('${_prefix}authorizePath', config.authorizePath),
      prefs.setString('${_prefix}apiBaseUrl', config.apiBaseUrl),
      prefs.setString('${_prefix}backendBaseUrl', config.backendBaseUrl),
      prefs.setString('${_prefix}callbackPath', config.callbackPath),
      prefs.setBool('${_prefix}useBackendFlow', config.useBackendFlow),
    ]);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((k) => k.startsWith(_prefix));
    for (final key in keys) {
      await prefs.remove(key);
    }
  }
}

/// example設定のProvider
final exampleConfigProvider =
    StateNotifierProvider<ExampleConfigNotifier, ExampleConfig>(
  (ref) => ExampleConfigNotifier(),
);

class ExampleConfigNotifier extends StateNotifier<ExampleConfig> {
  ExampleConfigNotifier() : super(const ExampleConfig());

  /// SharedPreferences から読み込んで state を更新
  Future<void> load() async {
    state = await ExampleConfigStore.load();
  }

  /// 設定を更新して保存
  Future<void> update(ExampleConfig config) async {
    state = config;
    await ExampleConfigStore.save(config);
  }

  /// 設定をリセット
  Future<void> reset() async {
    await ExampleConfigStore.clear();
    state = const ExampleConfig();
  }
}
