import 'package:freezed_annotation/freezed_annotation.dart';

part 'will_id_user.freezed.dart';
part 'will_id_user.g.dart';

/// Will IDユーザー情報
@freezed
class WillIdUser with _$WillIdUser {
  const factory WillIdUser({
    /// Will IDのユーザーID（サブジェクト）
    required String sub,

    /// メールアドレス
    String? email,

    /// メールアドレス確認済みフラグ
    @JsonKey(name: 'email_verified') @Default(false) bool emailVerified,

    /// 表示名
    String? name,

    /// ニックネーム
    String? nickname,

    /// プロフィール画像URL
    String? picture,

    /// 更新日時（UNIXタイムスタンプ）
    @JsonKey(name: 'updated_at') int? updatedAt,
  }) = _WillIdUser;

  factory WillIdUser.fromJson(Map<String, dynamic> json) =>
      _$WillIdUserFromJson(json);
}
