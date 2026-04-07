// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'supporter_status.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

SupporterStatus _$SupporterStatusFromJson(Map<String, dynamic> json) {
  return _SupporterStatus.fromJson(json);
}

/// @nodoc
mixin _$SupporterStatus {
  /// サポーター会員かどうか
  @JsonKey(name: 'is_supporter')
  bool get isSupporter => throw _privateConstructorUsedError;

  /// サポータープラン名
  @JsonKey(name: 'plan_name')
  String? get planName => throw _privateConstructorUsedError;

  /// サポーター開始日
  @JsonKey(name: 'started_at')
  DateTime? get startedAt => throw _privateConstructorUsedError;

  /// サポーター終了日（nullの場合は継続中）
  @JsonKey(name: 'expires_at')
  DateTime? get expiresAt => throw _privateConstructorUsedError;

  /// Serializes this SupporterStatus to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of SupporterStatus
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $SupporterStatusCopyWith<SupporterStatus> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $SupporterStatusCopyWith<$Res> {
  factory $SupporterStatusCopyWith(
          SupporterStatus value, $Res Function(SupporterStatus) then) =
      _$SupporterStatusCopyWithImpl<$Res, SupporterStatus>;
  @useResult
  $Res call(
      {@JsonKey(name: 'is_supporter') bool isSupporter,
      @JsonKey(name: 'plan_name') String? planName,
      @JsonKey(name: 'started_at') DateTime? startedAt,
      @JsonKey(name: 'expires_at') DateTime? expiresAt});
}

/// @nodoc
class _$SupporterStatusCopyWithImpl<$Res, $Val extends SupporterStatus>
    implements $SupporterStatusCopyWith<$Res> {
  _$SupporterStatusCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of SupporterStatus
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? isSupporter = null,
    Object? planName = freezed,
    Object? startedAt = freezed,
    Object? expiresAt = freezed,
  }) {
    return _then(_value.copyWith(
      isSupporter: null == isSupporter
          ? _value.isSupporter
          : isSupporter // ignore: cast_nullable_to_non_nullable
              as bool,
      planName: freezed == planName
          ? _value.planName
          : planName // ignore: cast_nullable_to_non_nullable
              as String?,
      startedAt: freezed == startedAt
          ? _value.startedAt
          : startedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      expiresAt: freezed == expiresAt
          ? _value.expiresAt
          : expiresAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$SupporterStatusImplCopyWith<$Res>
    implements $SupporterStatusCopyWith<$Res> {
  factory _$$SupporterStatusImplCopyWith(_$SupporterStatusImpl value,
          $Res Function(_$SupporterStatusImpl) then) =
      __$$SupporterStatusImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {@JsonKey(name: 'is_supporter') bool isSupporter,
      @JsonKey(name: 'plan_name') String? planName,
      @JsonKey(name: 'started_at') DateTime? startedAt,
      @JsonKey(name: 'expires_at') DateTime? expiresAt});
}

/// @nodoc
class __$$SupporterStatusImplCopyWithImpl<$Res>
    extends _$SupporterStatusCopyWithImpl<$Res, _$SupporterStatusImpl>
    implements _$$SupporterStatusImplCopyWith<$Res> {
  __$$SupporterStatusImplCopyWithImpl(
      _$SupporterStatusImpl _value, $Res Function(_$SupporterStatusImpl) _then)
      : super(_value, _then);

  /// Create a copy of SupporterStatus
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? isSupporter = null,
    Object? planName = freezed,
    Object? startedAt = freezed,
    Object? expiresAt = freezed,
  }) {
    return _then(_$SupporterStatusImpl(
      isSupporter: null == isSupporter
          ? _value.isSupporter
          : isSupporter // ignore: cast_nullable_to_non_nullable
              as bool,
      planName: freezed == planName
          ? _value.planName
          : planName // ignore: cast_nullable_to_non_nullable
              as String?,
      startedAt: freezed == startedAt
          ? _value.startedAt
          : startedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      expiresAt: freezed == expiresAt
          ? _value.expiresAt
          : expiresAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$SupporterStatusImpl implements _SupporterStatus {
  const _$SupporterStatusImpl(
      {@JsonKey(name: 'is_supporter') this.isSupporter = false,
      @JsonKey(name: 'plan_name') this.planName,
      @JsonKey(name: 'started_at') this.startedAt,
      @JsonKey(name: 'expires_at') this.expiresAt});

  factory _$SupporterStatusImpl.fromJson(Map<String, dynamic> json) =>
      _$$SupporterStatusImplFromJson(json);

  /// サポーター会員かどうか
  @override
  @JsonKey(name: 'is_supporter')
  final bool isSupporter;

  /// サポータープラン名
  @override
  @JsonKey(name: 'plan_name')
  final String? planName;

  /// サポーター開始日
  @override
  @JsonKey(name: 'started_at')
  final DateTime? startedAt;

  /// サポーター終了日（nullの場合は継続中）
  @override
  @JsonKey(name: 'expires_at')
  final DateTime? expiresAt;

  @override
  String toString() {
    return 'SupporterStatus(isSupporter: $isSupporter, planName: $planName, startedAt: $startedAt, expiresAt: $expiresAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$SupporterStatusImpl &&
            (identical(other.isSupporter, isSupporter) ||
                other.isSupporter == isSupporter) &&
            (identical(other.planName, planName) ||
                other.planName == planName) &&
            (identical(other.startedAt, startedAt) ||
                other.startedAt == startedAt) &&
            (identical(other.expiresAt, expiresAt) ||
                other.expiresAt == expiresAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, isSupporter, planName, startedAt, expiresAt);

  /// Create a copy of SupporterStatus
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$SupporterStatusImplCopyWith<_$SupporterStatusImpl> get copyWith =>
      __$$SupporterStatusImplCopyWithImpl<_$SupporterStatusImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$SupporterStatusImplToJson(
      this,
    );
  }
}

abstract class _SupporterStatus implements SupporterStatus {
  const factory _SupporterStatus(
          {@JsonKey(name: 'is_supporter') final bool isSupporter,
          @JsonKey(name: 'plan_name') final String? planName,
          @JsonKey(name: 'started_at') final DateTime? startedAt,
          @JsonKey(name: 'expires_at') final DateTime? expiresAt}) =
      _$SupporterStatusImpl;

  factory _SupporterStatus.fromJson(Map<String, dynamic> json) =
      _$SupporterStatusImpl.fromJson;

  /// サポーター会員かどうか
  @override
  @JsonKey(name: 'is_supporter')
  bool get isSupporter;

  /// サポータープラン名
  @override
  @JsonKey(name: 'plan_name')
  String? get planName;

  /// サポーター開始日
  @override
  @JsonKey(name: 'started_at')
  DateTime? get startedAt;

  /// サポーター終了日（nullの場合は継続中）
  @override
  @JsonKey(name: 'expires_at')
  DateTime? get expiresAt;

  /// Create a copy of SupporterStatus
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$SupporterStatusImplCopyWith<_$SupporterStatusImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
