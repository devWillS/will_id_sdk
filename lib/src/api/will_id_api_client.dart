import 'dart:convert';

import 'package:http/http.dart' as http;

import '../auth/auth_exception.dart';
import '../auth/will_id_auth_client.dart';
import '../models/supporter_status.dart';
import '../models/will_id_config.dart';
import '../models/will_id_user.dart';

/// Will ID APIクライアント
///
/// 認証済みAPIリクエストを行う。アクセストークンの管理は
/// [WillIdAuthClient]に委譲し、必要に応じて自動リフレッシュする。
class WillIdApiClient {
  WillIdApiClient({
    required WillIdConfig config,
    required WillIdAuthClient authClient,
    http.Client? httpClient,
  })  : _config = config,
        _authClient = authClient,
        _httpClient = httpClient ?? http.Client();

  final WillIdConfig _config;
  final WillIdAuthClient _authClient;
  final http.Client _httpClient;

  /// ログイン中のユーザー情報を取得する（/userinfo エンドポイント）
  Future<WillIdUser> getMe() async {
    final response = await _authenticatedGet(
      Uri.parse('${_config.authBaseUrl}/oauth2/userinfo'),
    );
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return WillIdUser.fromJson(json);
  }

  /// サポーターステータスを取得する
  Future<SupporterStatus> getSupporterStatus() async {
    final response = await _authenticatedGet(
      Uri.parse('${_config.apiBaseUrl}/v1/me/supporter'),
    );
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return SupporterStatus.fromJson(json);
  }

  // --- プライベートメソッド ---

  Future<http.Response> _authenticatedGet(Uri uri) async {
    final token = await _authClient.getValidToken();
    final response = await _httpClient.get(
      uri,
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );

    if (response.statusCode == 401) {
      throw const ApiException('認証が無効です。再ログインしてください。', statusCode: 401);
    }
    if (response.statusCode != 200) {
      throw ApiException(
        'APIリクエストに失敗しました: ${response.statusCode}',
        statusCode: response.statusCode,
      );
    }

    return response;
  }
}
