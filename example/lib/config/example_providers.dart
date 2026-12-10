import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:will_id_sdk/will_id_sdk.dart';

import 'example_config.dart';

/// exampleConfig から WillIdConfig を構築する
final exampleWillIdConfigProvider = Provider<WillIdConfig?>((ref) {
  final config = ref.watch(exampleConfigProvider);
  if (!config.isConfigured) return null;

  return WillIdConfig(
    clientId: config.clientId,
    redirectUri: config.redirectUri,
    authBaseUrl: config.authBaseUrl,
    authorizeEndpointPath: config.authorizeEndpointPath,
  );
});

/// BackendAuthClient のProvider（設定済みの場合のみ non-null）
final exampleBackendAuthClientProvider = Provider<BackendAuthClient?>((ref) {
  final willIdConfig = ref.watch(exampleWillIdConfigProvider);
  final config = ref.watch(exampleConfigProvider);
  if (willIdConfig == null || !config.isBackendConfigured) return null;

  return BackendAuthClient(
    config: willIdConfig,
    backendBaseUrl: config.backendBaseUrl,
    callbackPath: config.callbackPath,
  );
});

/// willIdAuthProvider のオーバーライド済みスコープを生成するためのヘルパー
///
/// backendAuthClientProvider のオーバーライドとセットで使う。
/// [exampleBackendAuthClientProvider] が null の場合は認証不可。
List<Override> buildExampleOverrides(BackendAuthClient? client) {
  if (client == null) return [];
  return [
    backendAuthClientProvider.overrideWithValue(client),
  ];
}
