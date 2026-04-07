// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'will_id_user.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

WillIdUser _$WillIdUserFromJson(Map<String, dynamic> json) {
  return _WillIdUser.fromJson(json);
}

/// @nodoc
mixin _$WillIdUser {
  /// Will IDのユーザーID（サブジェクト）
  String get sub => throw _privateConstructorUsedError;

  /// メールアドレス
  String? get email => throw _privateConstructorUsedError;

  /// メールアドレス確認済みフラグ
  @JsonKey(name: 'email_verified')
  bool get emailVerified => throw _privateConstructorUsedError;

  /// 表示名
  String? get name => throw _privateConstructorUsedError;

  /// ニックネーム
  String? get nickname => throw _privateConstructorUsedError;

  /// プロフィール画像URL
  String? get picture => throw _privateConstructorUsedError;

  /// 更新日時（UNIXタイムスタンプ）
  @JsonKey(name: 'updated_at')
  int? get updatedAt => throw _privateConstructorUsedError;

  /// Serializes this WillIdUser to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of WillIdUser
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $WillIdUserCopyWith<WillIdUser> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $WillIdUserCopyWith<$Res> {
  factory $WillIdUserCopyWith(
          WillIdUser value, $Res Function(WillIdUser) then) =
      _$WillIdUserCopyWithImpl<$Res, WillIdUser>;
  @useResult
  $Res call(
      {String sub,
      String? email,
      @JsonKey(name: 'email_verified') bool emailVerified,
      String? name,
      String? nickname,
      String? picture,
      @JsonKey(name: 'updated_at') int? updatedAt});
}

/// @nodoc
class _$WillIdUserCopyWithImpl<$Res, $Val extends WillIdUser>
    implements $WillIdUserCopyWith<$Res> {
  _$WillIdUserCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of WillIdUser
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? sub = null,
    Object? email = freezed,
    Object? emailVerified = null,
    Object? name = freezed,
    Object? nickname = freezed,
    Object? picture = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(_value.copyWith(
      sub: null == sub
          ? _value.sub
          : sub // ignore: cast_nullable_to_non_nullable
              as String,
      email: freezed == email
          ? _value.email
          : email // ignore: cast_nullable_to_non_nullable
              as String?,
      emailVerified: null == emailVerified
          ? _value.emailVerified
          : emailVerified // ignore: cast_nullable_to_non_nullable
              as bool,
      name: freezed == name
          ? _value.name
          : name // ignore: cast_nullable_to_non_nullable
              as String?,
      nickname: freezed == nickname
          ? _value.nickname
          : nickname // ignore: cast_nullable_to_non_nullable
              as String?,
      picture: freezed == picture
          ? _value.picture
          : picture // ignore: cast_nullable_to_non_nullable
              as String?,
      updatedAt: freezed == updatedAt
          ? _value.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as int?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$WillIdUserImplCopyWith<$Res>
    implements $WillIdUserCopyWith<$Res> {
  factory _$$WillIdUserImplCopyWith(
          _$WillIdUserImpl value, $Res Function(_$WillIdUserImpl) then) =
      __$$WillIdUserImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String sub,
      String? email,
      @JsonKey(name: 'email_verified') bool emailVerified,
      String? name,
      String? nickname,
      String? picture,
      @JsonKey(name: 'updated_at') int? updatedAt});
}

/// @nodoc
class __$$WillIdUserImplCopyWithImpl<$Res>
    extends _$WillIdUserCopyWithImpl<$Res, _$WillIdUserImpl>
    implements _$$WillIdUserImplCopyWith<$Res> {
  __$$WillIdUserImplCopyWithImpl(
      _$WillIdUserImpl _value, $Res Function(_$WillIdUserImpl) _then)
      : super(_value, _then);

  /// Create a copy of WillIdUser
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? sub = null,
    Object? email = freezed,
    Object? emailVerified = null,
    Object? name = freezed,
    Object? nickname = freezed,
    Object? picture = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(_$WillIdUserImpl(
      sub: null == sub
          ? _value.sub
          : sub // ignore: cast_nullable_to_non_nullable
              as String,
      email: freezed == email
          ? _value.email
          : email // ignore: cast_nullable_to_non_nullable
              as String?,
      emailVerified: null == emailVerified
          ? _value.emailVerified
          : emailVerified // ignore: cast_nullable_to_non_nullable
              as bool,
      name: freezed == name
          ? _value.name
          : name // ignore: cast_nullable_to_non_nullable
              as String?,
      nickname: freezed == nickname
          ? _value.nickname
          : nickname // ignore: cast_nullable_to_non_nullable
              as String?,
      picture: freezed == picture
          ? _value.picture
          : picture // ignore: cast_nullable_to_non_nullable
              as String?,
      updatedAt: freezed == updatedAt
          ? _value.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as int?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$WillIdUserImpl implements _WillIdUser {
  const _$WillIdUserImpl(
      {required this.sub,
      this.email,
      @JsonKey(name: 'email_verified') this.emailVerified = false,
      this.name,
      this.nickname,
      this.picture,
      @JsonKey(name: 'updated_at') this.updatedAt});

  factory _$WillIdUserImpl.fromJson(Map<String, dynamic> json) =>
      _$$WillIdUserImplFromJson(json);

  /// Will IDのユーザーID（サブジェクト）
  @override
  final String sub;

  /// メールアドレス
  @override
  final String? email;

  /// メールアドレス確認済みフラグ
  @override
  @JsonKey(name: 'email_verified')
  final bool emailVerified;

  /// 表示名
  @override
  final String? name;

  /// ニックネーム
  @override
  final String? nickname;

  /// プロフィール画像URL
  @override
  final String? picture;

  /// 更新日時（UNIXタイムスタンプ）
  @override
  @JsonKey(name: 'updated_at')
  final int? updatedAt;

  @override
  String toString() {
    return 'WillIdUser(sub: $sub, email: $email, emailVerified: $emailVerified, name: $name, nickname: $nickname, picture: $picture, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$WillIdUserImpl &&
            (identical(other.sub, sub) || other.sub == sub) &&
            (identical(other.email, email) || other.email == email) &&
            (identical(other.emailVerified, emailVerified) ||
                other.emailVerified == emailVerified) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.nickname, nickname) ||
                other.nickname == nickname) &&
            (identical(other.picture, picture) || other.picture == picture) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, sub, email, emailVerified, name,
      nickname, picture, updatedAt);

  /// Create a copy of WillIdUser
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$WillIdUserImplCopyWith<_$WillIdUserImpl> get copyWith =>
      __$$WillIdUserImplCopyWithImpl<_$WillIdUserImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$WillIdUserImplToJson(
      this,
    );
  }
}

abstract class _WillIdUser implements WillIdUser {
  const factory _WillIdUser(
      {required final String sub,
      final String? email,
      @JsonKey(name: 'email_verified') final bool emailVerified,
      final String? name,
      final String? nickname,
      final String? picture,
      @JsonKey(name: 'updated_at') final int? updatedAt}) = _$WillIdUserImpl;

  factory _WillIdUser.fromJson(Map<String, dynamic> json) =
      _$WillIdUserImpl.fromJson;

  /// Will IDのユーザーID（サブジェクト）
  @override
  String get sub;

  /// メールアドレス
  @override
  String? get email;

  /// メールアドレス確認済みフラグ
  @override
  @JsonKey(name: 'email_verified')
  bool get emailVerified;

  /// 表示名
  @override
  String? get name;

  /// ニックネーム
  @override
  String? get nickname;

  /// プロフィール画像URL
  @override
  String? get picture;

  /// 更新日時（UNIXタイムスタンプ）
  @override
  @JsonKey(name: 'updated_at')
  int? get updatedAt;

  /// Create a copy of WillIdUser
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$WillIdUserImplCopyWith<_$WillIdUserImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
