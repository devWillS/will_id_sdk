/// OAuth2認可コードの結果
///
/// 認可フロー（WebView / 外部ブラウザ）から取得した認可コードと
/// PKCE code_verifier をまとめて保持する。
/// [WillIdAuthClient.exchangeAuthCode]に渡して使用する。
class AuthCodeResult {
  const AuthCodeResult({
    required this.code,
    required this.codeVerifier,
  });

  /// 認可サーバーから返された認可コード
  final String code;

  /// 認可リクエスト時に生成したcode_verifier
  final String codeVerifier;
}
