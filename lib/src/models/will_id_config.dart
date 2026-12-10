import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'will_id_config.freezed.dart';

/// Will ID OAuth2認証の設定
@freezed
abstract class WillIdConfig with _$WillIdConfig {
  const WillIdConfig._();

  const factory WillIdConfig({
    /// OAuth2クライアントID
    required String clientId,

    /// 認証後のリダイレクトURI（カスタムスキーム）
    required String redirectUri,

    /// Will ID認証サーバーのベースURL
    @Default('https://devwill.net') String authBaseUrl,

    /// Will ID APIのベースURL
    @Default('https://api.devwill.net') String apiBaseUrl,

    /// 要求するOAuth2スコープ
    @Default(['openid', 'profile', 'email']) List<String> scopes,

    /// OAuth2認可エンドポイントのパス（デフォルト: '/oauth/authorize'）
    @Default('/oauth/authorize') String authorizeEndpointPath,

    /// トークンエンドポイントのパス（デフォルト: '/oauth/token'）
    ///
    /// Will ID サーバーの構成に応じて変更可能。
    @Default('/oauth/token') String tokenEndpointPath,

    /// InAppWebView の User-Agent カスタマイズ（null でデフォルト）
    String? webViewUserAgent,

    /// InAppWebView で JavaScript を有効にするか（デフォルト: true）
    @Default(true) bool webViewJavaScriptEnabled,

    /// InAppWebView で Cookie を有効にするか（デフォルト: true）
    @Default(true) bool webViewCookieEnabled,

    /// InAppWebView のカスタム設定（上級者向け）
    InAppWebViewSettings? webViewCustomSettings,
  }) = _WillIdConfig;

  /// dart-define 環境変数から設定を読み込む
  ///
  /// ```sh
  /// flutter run --dart-define=willIdClientId=xxx --dart-define=willIdRedirectUri=xxx
  /// ```
  factory WillIdConfig.fromEnvironment({
    String authBaseUrl = 'https://devwill.net',
    String apiBaseUrl = 'https://api.devwill.net',
    List<String> scopes = const ['openid', 'profile', 'email'],
    String authorizeEndpointPath = '/oauth/authorize',
    String tokenEndpointPath = '/oauth/token',
  }) {
    const clientId = String.fromEnvironment('willIdClientId');
    const redirectUri = String.fromEnvironment('willIdRedirectUri');
    const issuer = String.fromEnvironment('willIdIssuer');

    if (clientId.isEmpty || redirectUri.isEmpty) {
      throw ArgumentError(
        'willIdClientId と willIdRedirectUri は --dart-define で指定してください。',
      );
    }

    return WillIdConfig(
      clientId: clientId,
      redirectUri: redirectUri,
      authBaseUrl: issuer.isNotEmpty ? issuer : authBaseUrl,
      apiBaseUrl: apiBaseUrl,
      scopes: scopes,
      authorizeEndpointPath: authorizeEndpointPath,
      tokenEndpointPath: tokenEndpointPath,
    );
  }

  /// 認可エンドポイントの完全URL
  String get authorizeUrl => '$authBaseUrl$authorizeEndpointPath';

  /// トークンエンドポイントの完全URL
  String get tokenUrl => '$authBaseUrl$tokenEndpointPath';
}
