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

/// トークン交換に失敗した
class TokenExchangeException extends AuthException {
  const TokenExchangeException(super.message, {this.statusCode});

  final int? statusCode;
}

/// トークンリフレッシュに失敗した
class TokenRefreshException extends AuthException {
  const TokenRefreshException(super.message, {this.statusCode});

  final int? statusCode;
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

/// リダイレクトURIのオープンに失敗した
class LaunchUrlException extends AuthException {
  const LaunchUrlException(super.message);
}

/// APIリクエストに失敗した
class ApiException extends AuthException {
  const ApiException(super.message, {this.statusCode});

  final int? statusCode;
}
