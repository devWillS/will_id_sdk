import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/app_session.dart';
import '../models/auth_code_result.dart';
import '../models/will_id_config.dart';
import 'app_session_storage.dart';
import 'auth_exception.dart';

/// バックエンド仲介型の認証クライアント
///
/// Will IDの認可コードを自社バックエンドに送信し、
/// バックエンドがWill IDと検証を行った後に発行する
/// アプリ固有トークン（Sanctum等）を管理する。
///
/// ## フロー
/// ```
/// Flutter → Will ID認可 → code取得
///   → BackendAuthClient.loginWithCode()
///   → 自社バックエンドに code+codeVerifier を送信
///   → バックエンド: JWT検証 → アプリトークン発行
///   → AppSession として保存
/// ```
///
/// ## 使用例
/// ```dart
/// final backendAuth = BackendAuthClient(
///   config: willIdConfig,
///   backendBaseUrl: 'https://api.myapp.com',
///   callbackPath: '/api/auth/willid/callback',
/// );
///
/// final request = authClient.buildAuthorizeRequest();
/// // WebView等で request.url を開く → code を取得
///
/// final session = await backendAuth.loginWithCode(
///   AuthCodeResult(code: code, codeVerifier: request.codeVerifier),
/// );
/// ```
class BackendAuthClient {
  BackendAuthClient({
    required WillIdConfig config,
    required String backendBaseUrl,
    String callbackPath = '/api/auth/willid/callback',
    AppSessionStorage? storage,
    http.Client? httpClient,
    Map<String, String>? defaultHeaders,
  })  : _config = config,
        _backendBaseUrl = backendBaseUrl,
        _callbackPath = callbackPath,
        _storage = storage ?? AppSessionStorage(),
        _httpClient = httpClient ?? http.Client(),
        _defaultHeaders = defaultHeaders ?? const {};

  final WillIdConfig _config;
  final String _backendBaseUrl;
  final String _callbackPath;
  final AppSessionStorage _storage;
  final http.Client _httpClient;
  final Map<String, String> _defaultHeaders;

  /// 認可コードをバックエンドに送信してログインする
  ///
  /// バックエンドの callback エンドポイントに認可コード等を送信し、
  /// 返されたセッション情報を保存して返す。
  Future<AppSession> loginWithCode(
    AuthCodeResult result, {
    Map<String, dynamic>? extraBody,
    Map<String, String>? extraHeaders,
  }) async {
    final body = <String, dynamic>{
      'code': result.code,
      'code_verifier': result.codeVerifier,
      'redirect_uri': _config.redirectUri,
      'client_id': _config.clientId,
      'issuer': _config.authBaseUrl,
      ...?extraBody,
    };

    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      ..._defaultHeaders,
      ...?extraHeaders,
    };

    final response = await _httpClient.post(
      Uri.parse('$_backendBaseUrl$_callbackPath'),
      headers: headers,
      body: jsonEncode(body),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw TokenExchangeException(
        'バックエンドへの認証に失敗しました: ${response.body}',
        statusCode: response.statusCode,
      );
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final session = AppSession.fromJson(json);
    await _storage.saveSession(session);
    return session;
  }

  /// 保存されたセッションを復元する
  Future<AppSession?> restoreSession() async {
    try {
      return await _storage.loadSession();
    } on StorageException {
      return null;
    }
  }

  /// 保存されたセッションのトークンを取得する
  ///
  /// セッションがない場合は[NoSessionException]をスローする。
  Future<String> getValidToken() async {
    final session = await _storage.loadSession();
    if (session == null) throw const NoSessionException();
    return session.token;
  }

  /// ログアウトしてセッションを削除する
  Future<void> logout() async {
    await _storage.clearSession();
  }

  /// セッションが保存されているかどうか
  Future<bool> get hasSession => _storage.hasSession();
}
