import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../models/app_session.dart';
import '../models/will_id_auth_result.dart';
import 'auth_exception.dart';
import 'backend_auth_client.dart';

part 'will_id_auth_notifier.freezed.dart';

/// BackendAuthClient を提供するプロバイダー（アプリ側でoverride必須）
///
/// このプロバイダーは [WillIdAuthNotifier] が内部で使用する。
/// アプリ側では `backendAuthClientProvider` として再エクスポートされるため、
/// 直接このプロバイダーを参照する必要はない。
final backendAuthClientProvider = Provider<BackendAuthClient>(
  (ref) => throw UnimplementedError(
    'backendAuthClientProvider を ProviderScope の overrides で設定してください。',
  ),
);

/// Will ID 認証の状態
enum WillIdAuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
}

/// Will ID 認証状態を保持するデータクラス（freezed）
///
/// tcg_verse の `AuthState` を AsyncNotifier パターンに書き直して実装。
@freezed
abstract class WillIdAuthState with _$WillIdAuthState {
  const factory WillIdAuthState({
    @Default(WillIdAuthStatus.initial) WillIdAuthStatus status,
    AppSession? session,
    AuthException? error,
  }) = _WillIdAuthState;
}

/// Will ID 認証状態管理の AsyncNotifier
///
/// tcg_verse の `AuthViewModel`（StateNotifier）を AsyncNotifier ベースに書き直したもの。
///
/// ## エラーリカバリー戦略
/// - login 失敗時: `unauthenticated` + error セット
/// - logout は常に成功扱い（バックエンド通知失敗はログのみ）
/// - link/unlink 失敗時: `authenticated` を維持 + error セット
/// - refreshWillIdStatus 失敗時: `authenticated` を維持、古い値を維持（サイレント失敗）
class WillIdAuthNotifier extends AsyncNotifier<WillIdAuthState> {
  BackendAuthClient get _client => ref.read(backendAuthClientProvider);

  @override
  Future<WillIdAuthState> build() async {
    return _initialize();
  }

  /// セッション復元を試行してステータスを決定する
  Future<WillIdAuthState> _initialize() async {
    try {
      final session = await _client.restoreSession();
      if (session != null) {
        return WillIdAuthState(
          status: WillIdAuthStatus.authenticated,
          session: session,
        );
      }
      return const WillIdAuthState(status: WillIdAuthStatus.unauthenticated);
    } catch (_) {
      // 復元失敗時は破損データを削除して未認証状態に
      await _client.logout();
      return const WillIdAuthState(status: WillIdAuthStatus.unauthenticated);
    }
  }

  /// WebView から取得した認可コードでログインする
  Future<void> loginWithWillIdResult(WillIdAuthResult result) async {
    state = AsyncData(
      (state.value ?? const WillIdAuthState())
          .copyWith(status: WillIdAuthStatus.loading, error: null),
    );

    try {
      final session = await _client.loginWithIdToken(result);
      state = AsyncData(
        WillIdAuthState(
          status: WillIdAuthStatus.authenticated,
          session: session,
        ),
      );
    } on AuthException catch (e) {
      state = AsyncData(
        WillIdAuthState(
          status: WillIdAuthStatus.unauthenticated,
          error: e,
        ),
      );
    } catch (e) {
      state = AsyncData(
        WillIdAuthState(
          status: WillIdAuthStatus.unauthenticated,
          error: NetworkException(
            originalError: e,
            message: '予期しないエラーが発生しました: $e',
          ),
        ),
      );
    }
  }

  /// ログアウトする（常に成功扱い）
  Future<void> logout() async {
    try {
      await _client.logout();
    } catch (_) {
      // ログアウトはバックエンド通知失敗してもセッション削除を優先
    }
    state = const AsyncData(
      WillIdAuthState(status: WillIdAuthStatus.unauthenticated),
    );
  }

  /// Will ID を現在のアカウントに連携する
  Future<void> linkWillId(WillIdAuthResult result) async {
    final currentState = state.value;
    if (currentState == null) return;

    try {
      await _client.linkWillId(result);
      // 成功時: authenticated を維持し willIdLinked を true に更新
      final updatedSession = currentState.session?.copyWith(willIdLinked: true);
      state = AsyncData(
        currentState.copyWith(
          session: updatedSession,
          error: null,
        ),
      );
    } on AuthException catch (e) {
      // 失敗時: authenticated を維持し error をセット
      state = AsyncData(currentState.copyWith(error: e));
    } catch (e) {
      state = AsyncData(
        currentState.copyWith(
          error: NetworkException(
            originalError: e,
            message: 'Will ID 連携中にエラーが発生しました: $e',
          ),
        ),
      );
    }
  }

  /// Will ID 連携を解除する
  Future<void> unlinkWillId() async {
    final currentState = state.value;
    if (currentState == null) return;

    try {
      await _client.unlinkWillId();
      final updatedSession =
          currentState.session?.copyWith(willIdLinked: false);
      state = AsyncData(
        currentState.copyWith(
          session: updatedSession,
          error: null,
        ),
      );
    } on AuthException catch (e) {
      state = AsyncData(currentState.copyWith(error: e));
    } catch (e) {
      state = AsyncData(
        currentState.copyWith(
          error: NetworkException(
            originalError: e,
            message: 'Will ID 連携解除中にエラーが発生しました: $e',
          ),
        ),
      );
    }
  }

  /// Will ID 連携状態を最新に更新する（失敗時はサイレントに古い値を維持）
  Future<void> refreshWillIdStatus() async {
    final currentState = state.value;
    if (currentState == null || currentState.session == null) return;

    try {
      final statusData = await _client.getWillIdStatus();
      final willIdLinked = statusData['will_id_linked'] as bool? ?? false;
      final updatedSession =
          currentState.session!.copyWith(willIdLinked: willIdLinked);
      state = AsyncData(currentState.copyWith(session: updatedSession));
    } catch (_) {
      // サイレント失敗: 古い willIdLinked 値を維持
    }
  }
}

