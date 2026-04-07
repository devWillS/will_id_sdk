/// Will ID SDK の認証例外
sealed class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// ユーザーが認証フローをキャンセルした
class AuthCancelledException extends AuthException {
  const AuthCancelledException()
      : super('ユーザーが認証をキャンセルしました');
}

/// 認証サーバーからエラーが返された
class AuthServerException extends AuthException {
  const AuthServerException({
    required this.error,
    this.errorDescription,
  }) : super(errorDescription ?? error);

  final String error;
  final String? errorDescription;
}

/// セッションが存在しない（未ログイン）
class NoSessionException extends AuthException {
  const NoSessionException() : super('セッションが存在しません。ログインしてください。');
}

/// セキュアストレージの操作に失敗した
class StorageException extends AuthException {
  const StorageException(super.message);
}

/// PKCE検証に失敗した
class PkceException extends AuthException {
  const PkceException(super.message);
}

// =============================================================================
// 新フロー（id_token）向け例外クラス
// =============================================================================

/// Will ID サーバーへのトークンリクエスト失敗（Step 1: code → id_token）
class TokenExchangeException extends AuthException {
  const TokenExchangeException({
    this.statusCode,
    this.responseBody,
    String? message,
  }) : super(message ?? 'Failed to exchange code for id_token');

  final int? statusCode;
  final String? responseBody;
}

/// id_token がトークンレスポンスに含まれない
class MissingIdTokenException extends AuthException {
  const MissingIdTokenException()
      : super('id_token not found in token response');
}

/// バックエンドへの id_token 送信失敗（Step 2: id_token → Sanctum token）
class BackendAuthException extends AuthException {
  const BackendAuthException({
    this.statusCode,
    this.responseBody,
    String? message,
  }) : super(message ?? 'Failed to authenticate with backend');

  final int? statusCode;
  final String? responseBody;
}

/// Will ID 連携時の 409 Conflict（既に連携済み）
class AlreadyLinkedException extends AuthException {
  const AlreadyLinkedException()
      : super('Will ID is already linked to this account');
}

/// Will ID 連携解除時の権限エラー
class UnlinkPermissionException extends AuthException {
  const UnlinkPermissionException()
      : super('Insufficient permissions to unlink Will ID');
}

/// WebView の認可タイムアウト
class AuthorizationTimeoutException extends AuthException {
  const AuthorizationTimeoutException() : super('Authorization timed out');
}

/// ネットワークエラー（Dio の ConnectionError 等をラップ）
class NetworkException extends AuthException {
  const NetworkException({this.originalError, String? message})
      : super(message ?? 'Network error occurred');

  final dynamic originalError;
}
