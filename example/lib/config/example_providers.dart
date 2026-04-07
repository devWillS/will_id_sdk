import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:will_id_sdk/will_id_sdk.dart';

import 'example_config.dart';

/// exampleConfigProvider から動的に WillIdConfig を構築する
final exampleWillIdConfigProvider = Provider<WillIdConfig?>((ref) {
  final config = ref.watch(exampleConfigProvider);
  if (!config.isConfigured) return null;

  return WillIdConfig(
    clientId: config.clientId,
    redirectUri: config.redirectUri,
    authBaseUrl: config.authBaseUrl,
    authorizePath: config.authorizePath,
    apiBaseUrl: config.apiBaseUrl,
  );
});

/// exampleConfig から動的に WillIdAuthClient を構築する
final exampleAuthClientProvider = Provider<WillIdAuthClient?>((ref) {
  final config = ref.watch(exampleWillIdConfigProvider);
  if (config == null) return null;
  return WillIdAuthClient(config: config);
});

/// exampleConfig から動的に BackendAuthClient を構築する
final exampleBackendAuthClientProvider = Provider<BackendAuthClient?>((ref) {
  final willIdConfig = ref.watch(exampleWillIdConfigProvider);
  final config = ref.watch(exampleConfigProvider);
  if (willIdConfig == null) return null;
  if (!config.useBackendFlow || !config.isBackendConfigured) return null;

  return BackendAuthClient(
    config: willIdConfig,
    backendBaseUrl: config.backendBaseUrl,
    callbackPath: config.callbackPath,
  );
});

/// exampleConfig から動的に WillIdApiClient を構築する
final exampleApiClientProvider = Provider<WillIdApiClient?>((ref) {
  final config = ref.watch(exampleWillIdConfigProvider);
  final authClient = ref.watch(exampleAuthClientProvider);
  if (config == null || authClient == null) return null;
  return WillIdApiClient(config: config, authClient: authClient);
});

/// 直接フロー用 認証状態
final exampleAuthStateProvider = FutureProvider<AuthToken?>((ref) async {
  final authClient = ref.watch(exampleAuthClientProvider);
  if (authClient == null) return null;
  return authClient.restoreSession();
});

/// 直接フローでログイン済みかどうか
final exampleIsLoggedInProvider = Provider<bool>((ref) {
  final authState = ref.watch(exampleAuthStateProvider);
  return authState.when(
    data: (token) => token != null,
    loading: () => false,
    error: (_, __) => false,
  );
});

/// バックエンド仲介型フロー用 セッション状態
final exampleAppSessionProvider = FutureProvider<AppSession?>((ref) async {
  final backendAuth = ref.watch(exampleBackendAuthClientProvider);
  if (backendAuth == null) return null;
  return backendAuth.restoreSession();
});

/// バックエンド仲介型フローでログイン済みかどうか
final exampleIsAppLoggedInProvider = Provider<bool>((ref) {
  final session = ref.watch(exampleAppSessionProvider);
  return session.when(
    data: (s) => s != null,
    loading: () => false,
    error: (_, __) => false,
  );
});

/// ユーザー情報（直接フロー用）
final exampleCurrentUserProvider = FutureProvider<WillIdUser?>((ref) async {
  final isLoggedIn = ref.watch(exampleIsLoggedInProvider);
  if (!isLoggedIn) return null;
  final apiClient = ref.watch(exampleApiClientProvider);
  if (apiClient == null) return null;
  return apiClient.getMe();
});

/// サポーターステータス（直接フロー用）
final exampleSupporterStatusProvider =
    FutureProvider<SupporterStatus?>((ref) async {
  final isLoggedIn = ref.watch(exampleIsLoggedInProvider);
  if (!isLoggedIn) return null;
  final apiClient = ref.watch(exampleApiClientProvider);
  if (apiClient == null) return null;
  return apiClient.getSupporterStatus();
});
