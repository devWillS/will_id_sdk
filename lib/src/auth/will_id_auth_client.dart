import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../models/auth_code_result.dart';
import '../models/auth_token.dart';
import '../models/authorize_request.dart';
import '../models/will_id_config.dart';
import 'auth_exception.dart';
import 'pkce_helper.dart';
import 'token_storage.dart';

/// Will ID OAuth2認証クライアント
///
/// Authorization Code Flow with PKCEを使用してOAuth2認証を行う。
///
/// ## 外部ブラウザフロー（従来方式）
/// ```dart
/// final client = WillIdAuthClient(config: config);
/// await client.login(); // ブラウザ起動 → handleRedirect で完了
/// ```
///
/// ## WebView / カスタムフロー
/// ```dart
/// final request = client.buildAuthorizeRequest();
/// // WebView等で request.url を開く
/// // リダイレクトを受け取ったら:
/// final token = await client.exchangeAuthCode(
///   AuthCodeResult(code: code, codeVerifier: request.codeVerifier),
/// );
/// ```
class WillIdAuthClient {
  WillIdAuthClient({
    required WillIdConfig config,
    TokenStorage? storage,
    http.Client? httpClient,
  })  : _config = config,
        _storage = storage ?? TokenStorage(),
        _httpClient = httpClient ?? http.Client();

  final WillIdConfig _config;
  final TokenStorage _storage;
  final http.Client _httpClient;

  // 進行中の認証フロー用の状態（外部ブラウザフロー用）
  String? _pendingCodeVerifier;
  String? _pendingState;
  Completer<AuthToken>? _pendingCompleter;

  // ---------------------------------------------------------------------------
  // 公開API: 認可リクエスト構築
  // ---------------------------------------------------------------------------

  /// 認可リクエストを構築する
  ///
  /// WebViewフローや外部ブラウザフローの両方で使用可能。
  /// 返された[AuthorizeRequest.url]を任意の方法で開き、
  /// リダイレクトから取得した認可コードを[exchangeAuthCode]に渡す。
  ///
  /// [prompt] - 認可画面の表示制御（"login", "consent" 等）
  AuthorizeRequest buildAuthorizeRequest({String? prompt}) {
    final codeVerifier = PkceHelper.generateCodeVerifier();
    final codeChallenge = PkceHelper.generateCodeChallenge(codeVerifier);
    final state = PkceHelper.generateState();

    final params = {
      'response_type': 'code',
      'client_id': _config.clientId,
      'redirect_uri': _config.redirectUri,
      'scope': _config.scopes.join(' '),
      'state': state,
      'code_challenge': codeChallenge,
      'code_challenge_method': PkceHelper.challengeMethod,
      if (prompt != null) 'prompt': prompt,
    };

    final url = Uri.parse(_config.authorizeUrl).replace(
      queryParameters: params,
    );

    return AuthorizeRequest(
      url: url,
      codeVerifier: codeVerifier,
      state: state,
    );
  }

  // ---------------------------------------------------------------------------
  // 公開API: トークン交換（直接フロー）
  // ---------------------------------------------------------------------------

  /// 認可コードをWill IDサーバーと直接交換してトークンを取得する
  ///
  /// WebViewフローやカスタムフローで使用する。
  /// 取得したトークンはセキュアストレージに自動保存される。
  Future<AuthToken> exchangeAuthCode(AuthCodeResult result) async {
    final token = await _exchangeCodeForToken(
      code: result.code,
      codeVerifier: result.codeVerifier,
    );
    await _storage.saveToken(token);
    return token;
  }

  // ---------------------------------------------------------------------------
  // 公開API: 外部ブラウザフロー
  // ---------------------------------------------------------------------------

  /// 外部ブラウザで認証ログインフローを開始する
  ///
  /// ブラウザを開いてWill IDの認証画面に遷移する。
  /// リダイレクトは[handleRedirect]で処理する。
  Future<AuthToken> login() async {
    final request = buildAuthorizeRequest();

    _pendingCodeVerifier = request.codeVerifier;
    _pendingState = request.state;
    _pendingCompleter = Completer<AuthToken>();

    final launched = await launchUrl(
      request.url,
      mode: LaunchMode.externalApplication,
    );
    if (!launched) {
      _clearPendingState();
      throw const LaunchUrlException('認証URLを開けませんでした');
    }

    return _pendingCompleter!.future;
  }

  /// リダイレクトURIを処理する（外部ブラウザフロー用）
  ///
  /// アプリのURLスキームハンドラーからこのメソッドを呼び出す。
  Future<void> handleRedirect(Uri uri) async {
    if (_pendingCompleter == null || _pendingCompleter!.isCompleted) return;

    final error = uri.queryParameters['error'];
    if (error != null) {
      final description = uri.queryParameters['error_description'];
      _pendingCompleter!.completeError(
        AuthServerException(error: error, errorDescription: description),
      );
      _clearPendingState();
      return;
    }

    final code = uri.queryParameters['code'];
    final state = uri.queryParameters['state'];

    if (code == null) {
      _pendingCompleter!.completeError(
        const AuthServerException(error: 'missing_code'),
      );
      _clearPendingState();
      return;
    }

    if (state != _pendingState) {
      _pendingCompleter!.completeError(
        const PkceException('stateが一致しません。CSRF攻撃の可能性があります。'),
      );
      _clearPendingState();
      return;
    }

    try {
      final token = await _exchangeCodeForToken(
        code: code,
        codeVerifier: _pendingCodeVerifier!,
      );
      await _storage.saveToken(token);
      _pendingCompleter!.complete(token);
    } catch (e) {
      _pendingCompleter!.completeError(e);
    } finally {
      _clearPendingState();
    }
  }

  /// 認証フローをキャンセルする
  void cancelLogin() {
    if (_pendingCompleter != null && !_pendingCompleter!.isCompleted) {
      _pendingCompleter!.completeError(const AuthCancelledException());
    }
    _clearPendingState();
  }

  // ---------------------------------------------------------------------------
  // 公開API: トークン管理
  // ---------------------------------------------------------------------------

  /// 有効なアクセストークンを取得する
  ///
  /// トークンが期限切れの場合はリフレッシュを試みる。
  /// セッションがない場合は[NoSessionException]をスローする。
  Future<String> getValidToken() async {
    final token = await _storage.loadToken();
    if (token == null) throw const NoSessionException();

    if (!token.isExpired) return token.accessToken;

    if (token.refreshToken == null) {
      await _storage.clearToken();
      throw const NoSessionException();
    }

    final refreshed = await _refreshToken(token.refreshToken!);
    await _storage.saveToken(refreshed);
    return refreshed.accessToken;
  }

  /// 保存されたセッションを復元する
  ///
  /// アプリ起動時に呼び出す。セッションがない場合はnullを返す。
  Future<AuthToken?> restoreSession() async {
    try {
      final token = await _storage.loadToken();
      if (token == null) return null;

      if (!token.isExpired) return token;

      if (token.refreshToken != null) {
        final refreshed = await _refreshToken(token.refreshToken!);
        await _storage.saveToken(refreshed);
        return refreshed;
      }

      await _storage.clearToken();
      return null;
    } on StorageException {
      return null;
    }
  }

  /// ログアウトしてトークンを削除する
  Future<void> logout() async {
    await _storage.clearToken();
  }

  /// セッションが存在するかどうか
  Future<bool> get hasSession => _storage.hasToken();

  /// 現在の設定を取得する
  WillIdConfig get config => _config;

  // ---------------------------------------------------------------------------
  // プライベートメソッド
  // ---------------------------------------------------------------------------

  Future<AuthToken> _exchangeCodeForToken({
    required String code,
    required String codeVerifier,
  }) async {
    final response = await _httpClient.post(
      Uri.parse('${_config.authBaseUrl}/oauth2/token'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'grant_type': 'authorization_code',
        'code': code,
        'redirect_uri': _config.redirectUri,
        'client_id': _config.clientId,
        'code_verifier': codeVerifier,
      },
    );

    if (response.statusCode != 200) {
      throw TokenExchangeException(
        'トークン交換に失敗しました: ${response.body}',
        statusCode: response.statusCode,
      );
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return AuthToken.fromJson(json).copyWith(issuedAt: DateTime.now());
  }

  Future<AuthToken> _refreshToken(String refreshToken) async {
    final response = await _httpClient.post(
      Uri.parse('${_config.authBaseUrl}/oauth2/token'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'grant_type': 'refresh_token',
        'refresh_token': refreshToken,
        'client_id': _config.clientId,
      },
    );

    if (response.statusCode != 200) {
      throw TokenRefreshException(
        'トークンリフレッシュに失敗しました: ${response.body}',
        statusCode: response.statusCode,
      );
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final token = AuthToken.fromJson(json).copyWith(issuedAt: DateTime.now());

    if (token.refreshToken == null) {
      return token.copyWith(refreshToken: refreshToken);
    }
    return token;
  }

  void _clearPendingState() {
    _pendingCodeVerifier = null;
    _pendingState = null;
    _pendingCompleter = null;
  }
}
