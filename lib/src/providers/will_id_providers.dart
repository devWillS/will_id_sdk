import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/will_id_auth_notifier.dart';
import '../models/app_session.dart';

// backendAuthClientProvider は will_id_auth_notifier.dart で定義されている
export '../auth/will_id_auth_notifier.dart' show backendAuthClientProvider;

// =============================================================================
// AsyncNotifier ベースの認証状態 Providers
// =============================================================================

/// Will ID 認証状態の AsyncNotifierProvider
///
/// アプリ起動時にセッション復元を試行し、状態を返す。
///
/// ## 使用例
/// ```dart
/// final authAsync = ref.watch(willIdAuthProvider);
/// authAsync.when(
///   data: (state) => state.status == WillIdAuthStatus.authenticated
///     ? HomeScreen()
///     : LoginScreen(),
///   loading: () => LoadingScreen(),
///   error: (e, _) => ErrorScreen(),
/// );
/// ```
final willIdAuthProvider =
    AsyncNotifierProvider<WillIdAuthNotifier, WillIdAuthState>(
  WillIdAuthNotifier.new,
);

// =============================================================================
// ショートカット Providers
// =============================================================================

/// 認証済みかどうかのショートカット Provider
final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(
    willIdAuthProvider.select(
      (async) => async.when(
        data: (state) => state.status == WillIdAuthStatus.authenticated,
        loading: () => false,
        error: (_, __) => false,
      ),
    ),
  );
});

/// 現在のセッションのショートカット Provider
///
/// 未認証・ローディング中は null を返す。
final currentSessionProvider = Provider<AppSession?>((ref) {
  return ref.watch(
    willIdAuthProvider.select(
      (async) => async.whenOrNull(data: (state) => state.session),
    ),
  );
});
