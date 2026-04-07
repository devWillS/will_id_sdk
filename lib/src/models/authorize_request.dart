/// OAuth2認可リクエストの構成情報
///
/// [WillIdAuthClient.buildAuthorizeRequest]で生成される。
/// WebViewフローや外部ブラウザフローの両方で使用可能。
class AuthorizeRequest {
  const AuthorizeRequest({
    required this.url,
    required this.codeVerifier,
    required this.state,
  });

  /// 認可エンドポイントのURL（クエリパラメータ含む）
  final Uri url;

  /// PKCE code_verifier（トークン交換時に必要）
  final String codeVerifier;

  /// CSRFトークン（リダイレクト検証時に必要）
  final String state;
}
