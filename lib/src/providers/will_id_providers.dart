import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/will_id_api_client.dart';
import '../auth/backend_auth_client.dart';
import '../auth/will_id_auth_client.dart';
import '../models/app_session.dart';
import '../models/auth_token.dart';
import '../models/supporter_status.dart';
import '../models/will_id_user.dart';
import 'will_id_config_provider.dart';

// =============================================================================
// クライアント Providers
// =============================================================================

/// WillIdAuthClientのProvider（直接フロー用）
final willIdAuthClientProvider = Provider<WillIdAuthClient>((ref) {
  final config = ref.watch(willIdConfigProvider);
  return WillIdAuthClient(config: config);
});

/// WillIdApiClientのProvider
final willIdApiClientProvider = Provider<WillIdApiClient>((ref) {
  final config = ref.watch(willIdConfigProvider);
  final authClient = ref.watch(willIdAuthClientProvider);
  return WillIdApiClient(config: config, authClient: authClient);
});

/// BackendAuthClientのProvider（バックエンド仲介フロー用）
///
/// アプリ側でoverrideして使用する。
/// ```dart
/// backendAuthClientProvider.overrideWithValue(
///   BackendAuthClient(
///     config: config,
///     backendBaseUrl: 'https://api.myapp.com',
///   ),
/// )
/// ```
final backendAuthClientProvider = Provider<BackendAuthClient?>(
  (ref) => null,
);

// =============================================================================
// 直接フロー用の認証状態 Providers
// =============================================================================

/// 認証状態のProvider（直接フロー用）
///
/// アプリ起動時にセッションを復元し、ログイン済みの場合はAuthTokenを返す。
final authStateProvider = FutureProvider<AuthToken?>((ref) async {
  final authClient = ref.watch(willIdAuthClientProvider);
  return authClient.restoreSession();
});

/// ログイン済みかどうかのProvider（直接フロー用）
final isLoggedInProvider = Provider<bool>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.when(
    data: (token) => token != null,
    loading: () => false,
    error: (_, __) => false,
  );
});

// =============================================================================
// バックエンド仲介フロー用の認証状態 Providers
// =============================================================================

/// アプリセッション状態のProvider（バックエンド仲介フロー用）
///
/// アプリ起動時にセッションを復元する。
final appSessionProvider = FutureProvider<AppSession?>((ref) async {
  final backendAuth = ref.watch(backendAuthClientProvider);
  if (backendAuth == null) return null;
  return backendAuth.restoreSession();
});

/// アプリセッションでログイン済みかどうか
final isAppLoggedInProvider = Provider<bool>((ref) {
  final session = ref.watch(appSessionProvider);
  return session.when(
    data: (s) => s != null,
    loading: () => false,
    error: (_, __) => false,
  );
});

// =============================================================================
// Will ID ユーザー情報 Providers
// =============================================================================

/// 現在のユーザー情報のProvider
///
/// ログイン済みの場合にユーザー情報をfetchする。
final currentUserProvider = FutureProvider<WillIdUser?>((ref) async {
  final isLoggedIn = ref.watch(isLoggedInProvider);
  if (!isLoggedIn) return null;

  final apiClient = ref.watch(willIdApiClientProvider);
  return apiClient.getMe();
});

/// サポーターステータスのProvider
///
/// ログイン済みの場合にサポーターステータスをfetchする。
final supporterStatusProvider = FutureProvider<SupporterStatus?>((ref) async {
  final isLoggedIn = ref.watch(isLoggedInProvider);
  if (!isLoggedIn) return null;

  final apiClient = ref.watch(willIdApiClientProvider);
  return apiClient.getSupporterStatus();
});
