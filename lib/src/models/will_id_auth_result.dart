/// Will ID OAuth2認証フローの結果
///
/// WebView経由で認可コードを取得した後、トークン交換に必要な情報を保持する。
/// [BackendAuthClient.loginWithIdToken] に渡して使用する。
class WillIdAuthResult {
  const WillIdAuthResult({
    required this.code,
    required this.codeVerifier,
  });

  /// 認可サーバーから返された認可コード
  final String code;

  /// 認可リクエスト時に生成した PKCE code_verifier
  final String codeVerifier;
}
