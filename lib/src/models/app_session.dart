import 'dart:convert';

/// アプリバックエンドが返すセッション情報
///
/// Will IDの認可コードをアプリバックエンドに送信した結果として返される
/// アプリ固有のトークンとユーザー情報を保持する。
///
/// バックエンドのレスポンス形式に合わせて[fromJson]で生成する。
/// ```json
/// {
///   "token": "1|abc123...",
///   "token_type": "Bearer",
///   "user": { "id": 1, "name": "User", ... }
/// }
/// ```
class AppSession {
  const AppSession({
    required this.token,
    this.tokenType = 'Bearer',
    this.user,
    this.raw,
  });

  /// アプリバックエンドが発行したトークン（Sanctum等）
  final String token;

  /// トークン種別
  final String tokenType;

  /// ユーザー情報（バックエンドのレスポンスをそのまま保持）
  final Map<String, dynamic>? user;

  /// バックエンドレスポンスの生データ
  final Map<String, dynamic>? raw;

  factory AppSession.fromJson(Map<String, dynamic> json) {
    return AppSession(
      token: json['token'] as String,
      tokenType: json['token_type'] as String? ?? 'Bearer',
      user: json['user'] as Map<String, dynamic>?,
      raw: json,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'token': token,
      'token_type': tokenType,
      if (user != null) 'user': user,
    };
  }

  /// Authorization ヘッダー値
  String get authorizationHeader => '$tokenType $token';

  /// JSONエンコード文字列に変換
  String encode() => jsonEncode(toJson());

  /// JSONエンコード文字列からデコード
  static AppSession decode(String encoded) {
    return AppSession.fromJson(jsonDecode(encoded) as Map<String, dynamic>);
  }
}
