// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'will_id_config.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

/// @nodoc
mixin _$WillIdConfig {
  /// OAuth2クライアントID
  String get clientId => throw _privateConstructorUsedError;

  /// 認証後のリダイレクトURI（カスタムスキーム）
  String get redirectUri => throw _privateConstructorUsedError;

  /// Will ID認証サーバーのベースURL
  String get authBaseUrl => throw _privateConstructorUsedError;

  /// Will ID APIのベースURL
  String get apiBaseUrl => throw _privateConstructorUsedError;

  /// 要求するOAuth2スコープ
  List<String> get scopes => throw _privateConstructorUsedError;

  /// OAuth2認可エンドポイントのパス
  String get authorizePath => throw _privateConstructorUsedError;

  /// Create a copy of WillIdConfig
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $WillIdConfigCopyWith<WillIdConfig> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $WillIdConfigCopyWith<$Res> {
  factory $WillIdConfigCopyWith(
          WillIdConfig value, $Res Function(WillIdConfig) then) =
      _$WillIdConfigCopyWithImpl<$Res, WillIdConfig>;
  @useResult
  $Res call(
      {String clientId,
      String redirectUri,
      String authBaseUrl,
      String apiBaseUrl,
      List<String> scopes,
      String authorizePath});
}

/// @nodoc
class _$WillIdConfigCopyWithImpl<$Res, $Val extends WillIdConfig>
    implements $WillIdConfigCopyWith<$Res> {
  _$WillIdConfigCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of WillIdConfig
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? clientId = null,
    Object? redirectUri = null,
    Object? authBaseUrl = null,
    Object? apiBaseUrl = null,
    Object? scopes = null,
    Object? authorizePath = null,
  }) {
    return _then(_value.copyWith(
      clientId: null == clientId
          ? _value.clientId
          : clientId // ignore: cast_nullable_to_non_nullable
              as String,
      redirectUri: null == redirectUri
          ? _value.redirectUri
          : redirectUri // ignore: cast_nullable_to_non_nullable
              as String,
      authBaseUrl: null == authBaseUrl
          ? _value.authBaseUrl
          : authBaseUrl // ignore: cast_nullable_to_non_nullable
              as String,
      apiBaseUrl: null == apiBaseUrl
          ? _value.apiBaseUrl
          : apiBaseUrl // ignore: cast_nullable_to_non_nullable
              as String,
      scopes: null == scopes
          ? _value.scopes
          : scopes // ignore: cast_nullable_to_non_nullable
              as List<String>,
      authorizePath: null == authorizePath
          ? _value.authorizePath
          : authorizePath // ignore: cast_nullable_to_non_nullable
              as String,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$WillIdConfigImplCopyWith<$Res>
    implements $WillIdConfigCopyWith<$Res> {
  factory _$$WillIdConfigImplCopyWith(
          _$WillIdConfigImpl value, $Res Function(_$WillIdConfigImpl) then) =
      __$$WillIdConfigImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String clientId,
      String redirectUri,
      String authBaseUrl,
      String apiBaseUrl,
      List<String> scopes,
      String authorizePath});
}

/// @nodoc
class __$$WillIdConfigImplCopyWithImpl<$Res>
    extends _$WillIdConfigCopyWithImpl<$Res, _$WillIdConfigImpl>
    implements _$$WillIdConfigImplCopyWith<$Res> {
  __$$WillIdConfigImplCopyWithImpl(
      _$WillIdConfigImpl _value, $Res Function(_$WillIdConfigImpl) _then)
      : super(_value, _then);

  /// Create a copy of WillIdConfig
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? clientId = null,
    Object? redirectUri = null,
    Object? authBaseUrl = null,
    Object? apiBaseUrl = null,
    Object? scopes = null,
    Object? authorizePath = null,
  }) {
    return _then(_$WillIdConfigImpl(
      clientId: null == clientId
          ? _value.clientId
          : clientId // ignore: cast_nullable_to_non_nullable
              as String,
      redirectUri: null == redirectUri
          ? _value.redirectUri
          : redirectUri // ignore: cast_nullable_to_non_nullable
              as String,
      authBaseUrl: null == authBaseUrl
          ? _value.authBaseUrl
          : authBaseUrl // ignore: cast_nullable_to_non_nullable
              as String,
      apiBaseUrl: null == apiBaseUrl
          ? _value.apiBaseUrl
          : apiBaseUrl // ignore: cast_nullable_to_non_nullable
              as String,
      scopes: null == scopes
          ? _value._scopes
          : scopes // ignore: cast_nullable_to_non_nullable
              as List<String>,
      authorizePath: null == authorizePath
          ? _value.authorizePath
          : authorizePath // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc

class _$WillIdConfigImpl extends _WillIdConfig {
  const _$WillIdConfigImpl(
      {required this.clientId,
      required this.redirectUri,
      this.authBaseUrl = 'https://devwill.net',
      this.apiBaseUrl = 'https://api.devwill.net',
      final List<String> scopes = const ['openid', 'profile', 'email'],
      this.authorizePath = '/oauth/authorize'})
      : _scopes = scopes,
        super._();

  /// OAuth2クライアントID
  @override
  final String clientId;

  /// 認証後のリダイレクトURI（カスタムスキーム）
  @override
  final String redirectUri;

  /// Will ID認証サーバーのベースURL
  @override
  @JsonKey()
  final String authBaseUrl;

  /// Will ID APIのベースURL
  @override
  @JsonKey()
  final String apiBaseUrl;

  /// 要求するOAuth2スコープ
  final List<String> _scopes;

  /// 要求するOAuth2スコープ
  @override
  @JsonKey()
  List<String> get scopes {
    if (_scopes is EqualUnmodifiableListView) return _scopes;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_scopes);
  }

  /// OAuth2認可エンドポイントのパス
  @override
  @JsonKey()
  final String authorizePath;

  @override
  String toString() {
    return 'WillIdConfig(clientId: $clientId, redirectUri: $redirectUri, authBaseUrl: $authBaseUrl, apiBaseUrl: $apiBaseUrl, scopes: $scopes, authorizePath: $authorizePath)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$WillIdConfigImpl &&
            (identical(other.clientId, clientId) ||
                other.clientId == clientId) &&
            (identical(other.redirectUri, redirectUri) ||
                other.redirectUri == redirectUri) &&
            (identical(other.authBaseUrl, authBaseUrl) ||
                other.authBaseUrl == authBaseUrl) &&
            (identical(other.apiBaseUrl, apiBaseUrl) ||
                other.apiBaseUrl == apiBaseUrl) &&
            const DeepCollectionEquality().equals(other._scopes, _scopes) &&
            (identical(other.authorizePath, authorizePath) ||
                other.authorizePath == authorizePath));
  }

  @override
  int get hashCode => Object.hash(
      runtimeType,
      clientId,
      redirectUri,
      authBaseUrl,
      apiBaseUrl,
      const DeepCollectionEquality().hash(_scopes),
      authorizePath);

  /// Create a copy of WillIdConfig
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$WillIdConfigImplCopyWith<_$WillIdConfigImpl> get copyWith =>
      __$$WillIdConfigImplCopyWithImpl<_$WillIdConfigImpl>(this, _$identity);
}

abstract class _WillIdConfig extends WillIdConfig {
  const factory _WillIdConfig(
      {required final String clientId,
      required final String redirectUri,
      final String authBaseUrl,
      final String apiBaseUrl,
      final List<String> scopes,
      final String authorizePath}) = _$WillIdConfigImpl;
  const _WillIdConfig._() : super._();

  /// OAuth2クライアントID
  @override
  String get clientId;

  /// 認証後のリダイレクトURI（カスタムスキーム）
  @override
  String get redirectUri;

  /// Will ID認証サーバーのベースURL
  @override
  String get authBaseUrl;

  /// Will ID APIのベースURL
  @override
  String get apiBaseUrl;

  /// 要求するOAuth2スコープ
  @override
  List<String> get scopes;

  /// OAuth2認可エンドポイントのパス
  @override
  String get authorizePath;

  /// Create a copy of WillIdConfig
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$WillIdConfigImplCopyWith<_$WillIdConfigImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
