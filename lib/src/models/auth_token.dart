import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_token.freezed.dart';
part 'auth_token.g.dart';

/// OAuth2認証トークン
@freezed
class AuthToken with _$AuthToken {
  const AuthToken._();

  const factory AuthToken({
    /// アクセストークン
    @JsonKey(name: 'access_token') required String accessToken,

    /// リフレッシュトークン
    @JsonKey(name: 'refresh_token') String? refreshToken,

    /// IDトークン（OpenID Connect）
    @JsonKey(name: 'id_token') String? idToken,

    /// トークン種別（通常は "Bearer"）
    @JsonKey(name: 'token_type') @Default('Bearer') String tokenType,

    /// アクセストークンの有効期限（秒）
    @JsonKey(name: 'expires_in') int? expiresIn,

    /// トークン取得日時
    DateTime? issuedAt,
  }) = _AuthToken;

  factory AuthToken.fromJson(Map<String, dynamic> json) =>
      _$AuthTokenFromJson(json);

  /// トークンが有効期限切れかどうか（5分のバッファを持つ）
  bool get isExpired {
    if (issuedAt == null || expiresIn == null) return false;
    final expiry = issuedAt!.add(Duration(seconds: expiresIn!));
    return DateTime.now().isAfter(expiry.subtract(const Duration(minutes: 5)));
  }
}
