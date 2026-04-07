/// アプリバックエンドが返すセッション情報
///
/// Will IDの id_token をアプリバックエンドに送信した結果として返される
/// アプリ固有のトークンとユーザー情報を保持する。
///
/// バックエンドのレスポンス形式に合わせて[fromJson]で生成する。
/// ```json
/// {
///   "token": "1|abc123...",
///   "token_type": "Bearer",
///   "user": { "id": 1, "name": "User", "will_id_linked": true, ... }
/// }
/// ```
class AppSession {
  const AppSession({
    required this.token,
    this.tokenType = 'Bearer',
    this.user,
    this.willIdLinked = false,
    this.raw,
  });

  /// アプリバックエンドが発行したトークン（Sanctum等）
  final String token;

  /// トークン種別
  final String tokenType;

  /// ユーザー情報（バックエンドのレスポンスをそのまま保持）
  final Map<String, dynamic>? user;

  /// Will ID 連携済みかどうか
  final bool willIdLinked;

  /// バックエンドレスポンスの生データ
  final Map<String, dynamic>? raw;

  factory AppSession.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>?;
    final willIdLinked = user?['will_id_linked'] as bool? ?? false;

    return AppSession(
      token: json['token'] as String,
      tokenType: json['token_type'] as String? ?? 'Bearer',
      user: user,
      willIdLinked: willIdLinked,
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

  AppSession copyWith({
    String? token,
    String? tokenType,
    Map<String, dynamic>? user,
    bool? willIdLinked,
    Map<String, dynamic>? raw,
  }) {
    return AppSession(
      token: token ?? this.token,
      tokenType: tokenType ?? this.tokenType,
      user: user ?? this.user,
      willIdLinked: willIdLinked ?? this.willIdLinked,
      raw: raw ?? this.raw,
    );
  }

  /// Authorization ヘッダー値
  String get authorizationHeader => '$tokenType $token';
}
