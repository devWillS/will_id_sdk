import 'package:freezed_annotation/freezed_annotation.dart';

part 'supporter_status.freezed.dart';
part 'supporter_status.g.dart';

/// サポーターステータス
@freezed
class SupporterStatus with _$SupporterStatus {
  const factory SupporterStatus({
    /// サポーター会員かどうか
    @JsonKey(name: 'is_supporter') @Default(false) bool isSupporter,

    /// サポータープラン名
    @JsonKey(name: 'plan_name') String? planName,

    /// サポーター開始日
    @JsonKey(name: 'started_at') DateTime? startedAt,

    /// サポーター終了日（nullの場合は継続中）
    @JsonKey(name: 'expires_at') DateTime? expiresAt,
  }) = _SupporterStatus;

  factory SupporterStatus.fromJson(Map<String, dynamic> json) =>
      _$SupporterStatusFromJson(json);
}
