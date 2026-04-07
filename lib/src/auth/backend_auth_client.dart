import 'package:dio/dio.dart';

import '../models/app_session.dart';
import '../models/will_id_auth_result.dart';
import '../models/will_id_config.dart';
import 'app_session_storage.dart';
import 'auth_exception.dart';

/// バックエンド仲介型の認証クライアント
///
/// Will IDの認可コードをフロントエンドで id_token に交換し、
/// その id_token を自社バックエンドに送信して Sanctum トークンを取得する。
///
/// ## フロー
/// ```
/// Flutter → WillIdWebView で認可コード取得
///   → BackendAuthClient.loginWithIdToken()
///   → Step1: Will ID サーバーへ POST /oauth2/token → id_token 取得
///   → Step2: バックエンドへ POST /auth/willid/callback (will_id_token: idToken)
///   → AppSession として保存
/// ```
///
/// ## 使用例
/// ```dart
/// final backendAuth = BackendAuthClient(
///   config: willIdConfig,
///   backendBaseUrl: 'https://api.myapp.com',
/// );
///
/// // WillIdWebView からの結果を渡す
/// final session = await backendAuth.loginWithIdToken(result);
/// ```
class BackendAuthClient {
  BackendAuthClient({
    required WillIdConfig config,
    required String backendBaseUrl,
    String callbackPath = '/auth/willid/callback',
    String linkPath = '/auth/willid/link',
    String unlinkPath = '/auth/willid/link',
    String statusPath = '/auth/willid/status',
    AppSessionStorage? storage,
    Dio? dio,
  })  : _config = config,
        _backendBaseUrl = backendBaseUrl,
        _callbackPath = callbackPath,
        _linkPath = linkPath,
        _unlinkPath = unlinkPath,
        _statusPath = statusPath,
        _storage = storage ?? AppSessionStorage(),
        _dio = dio ??
            Dio(
              BaseOptions(
                headers: {'Accept': 'application/json'},
              ),
            );

  final WillIdConfig _config;
  final String _backendBaseUrl;
  final String _callbackPath;
  final String _linkPath;
  final String _unlinkPath;
  final String _statusPath;
  final AppSessionStorage _storage;
  final Dio _dio;

  /// Will ID の認可コードから id_token を取得し、バックエンドでログインする
  ///
  /// Step1: Will ID サーバーへ code + codeVerifier を送信 → id_token 取得
  /// Step2: id_token をバックエンドに送信 → Sanctum トークン取得
  Future<AppSession> loginWithIdToken(WillIdAuthResult result) async {
    final idToken = await _fetchIdToken(result);

    Response<dynamic> response;
    try {
      response = await _dio.post(
        '$_backendBaseUrl$_callbackPath',
        data: {'will_id_token': idToken},
        options: Options(contentType: Headers.jsonContentType),
      );
    } on DioException catch (e) {
      throw NetworkException(
        originalError: e,
        message: 'バックエンドへの接続に失敗しました: ${e.message}',
      );
    }

    final statusCode = response.statusCode ?? 0;
    if (statusCode != 200 && statusCode != 201) {
      throw BackendAuthException(
        statusCode: statusCode,
        responseBody: response.data?.toString(),
      );
    }

    final json = Map<String, dynamic>.from(response.data as Map<dynamic, dynamic>);
    final session = AppSession.fromJson(json);
    await _storage.saveSession(session);
    return session;
  }

  /// Will ID の認可コードから id_token を取得し、既存アカウントに連携する
  ///
  /// 認証済みトークンを Authorization ヘッダーに付与して送信する。
  Future<void> linkWillId(WillIdAuthResult result) async {
    final idToken = await _fetchIdToken(result);
    final authToken = await _getAuthToken();

    try {
      await _dio.post(
        '$_backendBaseUrl$_linkPath',
        data: {'will_id_token': idToken},
        options: Options(
          contentType: Headers.jsonContentType,
          headers: {'Authorization': authToken},
        ),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        throw const AlreadyLinkedException();
      }
      throw NetworkException(
        originalError: e,
        message: 'Will ID 連携に失敗しました: ${e.message}',
      );
    }
  }

  /// Will ID 連携を解除する
  ///
  /// DELETE リクエストで連携解除を要求する。
  Future<void> unlinkWillId() async {
    final authToken = await _getAuthToken();

    try {
      await _dio.delete(
        '$_backendBaseUrl$_unlinkPath',
        options: Options(
          headers: {'Authorization': authToken},
        ),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) {
        throw const UnlinkPermissionException();
      }
      throw NetworkException(
        originalError: e,
        message: 'Will ID 連携解除に失敗しました: ${e.message}',
      );
    }
  }

  /// Will ID 連携状態を確認する
  ///
  /// `{ will_id_linked: bool, will_id_linked_at: String? }` を返す。
  Future<Map<String, dynamic>> getWillIdStatus() async {
    final authToken = await _getAuthToken();

    try {
      final response = await _dio.get(
        '$_backendBaseUrl$_statusPath',
        options: Options(
          headers: {'Authorization': authToken},
        ),
      );
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw NetworkException(
        originalError: e,
        message: 'Will ID ステータス取得に失敗しました: ${e.message}',
      );
    }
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
  /// セッションがない場合は [NoSessionException] をスローする。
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

  // ---------------------------------------------------------------------------
  // 内部メソッド
  // ---------------------------------------------------------------------------

  /// Will ID サーバーに code + codeVerifier を送信して id_token を取得する（Step 1）
  Future<String> _fetchIdToken(WillIdAuthResult result) async {
    final Response<dynamic> response;
    try {
      response = await _dio.post(
        _config.tokenUrl,
        data: {
          'grant_type': 'authorization_code',
          'code': result.code,
          'client_id': _config.clientId,
          'redirect_uri': _config.redirectUri,
          'code_verifier': result.codeVerifier,
        },
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
        ),
      );
    } on DioException catch (e) {
      throw TokenExchangeException(
        statusCode: e.response?.statusCode,
        responseBody: e.response?.data?.toString(),
        message: 'Will ID サーバーへのトークンリクエストに失敗しました: ${e.message}',
      );
    }

    final statusCode = response.statusCode ?? 0;
    if (statusCode != 200) {
      throw TokenExchangeException(
        statusCode: statusCode,
        responseBody: response.data?.toString(),
      );
    }

    final idToken = response.data?['id_token'] as String?;
    if (idToken == null || idToken.isEmpty) {
      throw const MissingIdTokenException();
    }

    return idToken;
  }

  /// ストレージからトークンを取得して Authorization ヘッダー値を返す
  Future<String> _getAuthToken() async {
    final session = await _storage.loadSession();
    if (session == null) throw const NoSessionException();
    return session.authorizationHeader;
  }
}
