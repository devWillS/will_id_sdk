// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'will_id_config.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$WillIdConfig {
  /// OAuth2クライアントID
  String get clientId;

  /// 認証後のリダイレクトURI（カスタムスキーム）
  String get redirectUri;

  /// Will ID認証サーバーのベースURL
  String get authBaseUrl;

  /// Will ID APIのベースURL
  String get apiBaseUrl;

  /// 要求するOAuth2スコープ
  List<String> get scopes;

  /// OAuth2認可エンドポイントのパス（デフォルト: '/oauth/authorize'）
  String get authorizeEndpointPath;

  /// トークンエンドポイントのパス（デフォルト: '/oauth/token'）
  ///
  /// Will ID サーバーの構成に応じて変更可能。
  String get tokenEndpointPath;

  /// InAppWebView の User-Agent カスタマイズ（null でデフォルト）
  String? get webViewUserAgent;

  /// InAppWebView で JavaScript を有効にするか（デフォルト: true）
  bool get webViewJavaScriptEnabled;

  /// InAppWebView で Cookie を有効にするか（デフォルト: true）
  bool get webViewCookieEnabled;

  /// InAppWebView のカスタム設定（上級者向け）
  InAppWebViewSettings? get webViewCustomSettings;

  /// Create a copy of WillIdConfig
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $WillIdConfigCopyWith<WillIdConfig> get copyWith =>
      _$WillIdConfigCopyWithImpl<WillIdConfig>(
          this as WillIdConfig, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as WillIdConfig;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is WillIdConfig &&
            (identical(other.clientId, _this.clientId) ||
                other.clientId == _this.clientId) &&
            (identical(other.redirectUri, _this.redirectUri) ||
                other.redirectUri == _this.redirectUri) &&
            (identical(other.authBaseUrl, _this.authBaseUrl) ||
                other.authBaseUrl == _this.authBaseUrl) &&
            (identical(other.apiBaseUrl, _this.apiBaseUrl) ||
                other.apiBaseUrl == _this.apiBaseUrl) &&
            const DeepCollectionEquality().equals(other.scopes, _this.scopes) &&
            (identical(
                    other.authorizeEndpointPath, _this.authorizeEndpointPath) ||
                other.authorizeEndpointPath == _this.authorizeEndpointPath) &&
            (identical(other.tokenEndpointPath, _this.tokenEndpointPath) ||
                other.tokenEndpointPath == _this.tokenEndpointPath) &&
            (identical(other.webViewUserAgent, _this.webViewUserAgent) ||
                other.webViewUserAgent == _this.webViewUserAgent) &&
            (identical(other.webViewJavaScriptEnabled,
                    _this.webViewJavaScriptEnabled) ||
                other.webViewJavaScriptEnabled ==
                    _this.webViewJavaScriptEnabled) &&
            (identical(
                    other.webViewCookieEnabled, _this.webViewCookieEnabled) ||
                other.webViewCookieEnabled == _this.webViewCookieEnabled) &&
            (identical(
                    other.webViewCustomSettings, _this.webViewCustomSettings) ||
                other.webViewCustomSettings == _this.webViewCustomSettings));
  }

  @override
  int get hashCode {
    final _this = this as WillIdConfig;
    return Object.hash(
        runtimeType,
        _this.clientId,
        _this.redirectUri,
        _this.authBaseUrl,
        _this.apiBaseUrl,
        const DeepCollectionEquality().hash(_this.scopes),
        _this.authorizeEndpointPath,
        _this.tokenEndpointPath,
        _this.webViewUserAgent,
        _this.webViewJavaScriptEnabled,
        _this.webViewCookieEnabled,
        _this.webViewCustomSettings);
  }

  @override
  String toString() {
    final _this = this as WillIdConfig;
    return 'WillIdConfig(clientId: ${_this.clientId}, redirectUri: ${_this.redirectUri}, authBaseUrl: ${_this.authBaseUrl}, apiBaseUrl: ${_this.apiBaseUrl}, scopes: ${_this.scopes}, authorizeEndpointPath: ${_this.authorizeEndpointPath}, tokenEndpointPath: ${_this.tokenEndpointPath}, webViewUserAgent: ${_this.webViewUserAgent}, webViewJavaScriptEnabled: ${_this.webViewJavaScriptEnabled}, webViewCookieEnabled: ${_this.webViewCookieEnabled}, webViewCustomSettings: ${_this.webViewCustomSettings})';
  }
}

/// @nodoc
abstract mixin class $WillIdConfigCopyWith<$Res> {
  factory $WillIdConfigCopyWith(
          WillIdConfig value, $Res Function(WillIdConfig) _then) =
      _$WillIdConfigCopyWithImpl;
  @useResult
  $Res call(
      {String clientId,
      String redirectUri,
      String authBaseUrl,
      String apiBaseUrl,
      List<String> scopes,
      String authorizeEndpointPath,
      String tokenEndpointPath,
      String? webViewUserAgent,
      bool webViewJavaScriptEnabled,
      bool webViewCookieEnabled,
      InAppWebViewSettings? webViewCustomSettings});
}

/// @nodoc
class _$WillIdConfigCopyWithImpl<$Res> implements $WillIdConfigCopyWith<$Res> {
  _$WillIdConfigCopyWithImpl(this._self, this._then);

  final WillIdConfig _self;
  final $Res Function(WillIdConfig) _then;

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
    Object? authorizeEndpointPath = null,
    Object? tokenEndpointPath = null,
    Object? webViewUserAgent = freezed,
    Object? webViewJavaScriptEnabled = null,
    Object? webViewCookieEnabled = null,
    Object? webViewCustomSettings = freezed,
  }) {
    return _then(WillIdConfig(
      clientId: null == clientId
          ? _self.clientId
          : clientId // ignore: cast_nullable_to_non_nullable
              as String,
      redirectUri: null == redirectUri
          ? _self.redirectUri
          : redirectUri // ignore: cast_nullable_to_non_nullable
              as String,
      authBaseUrl: null == authBaseUrl
          ? _self.authBaseUrl
          : authBaseUrl // ignore: cast_nullable_to_non_nullable
              as String,
      apiBaseUrl: null == apiBaseUrl
          ? _self.apiBaseUrl
          : apiBaseUrl // ignore: cast_nullable_to_non_nullable
              as String,
      scopes: null == scopes
          ? _self.scopes
          : scopes // ignore: cast_nullable_to_non_nullable
              as List<String>,
      authorizeEndpointPath: null == authorizeEndpointPath
          ? _self.authorizeEndpointPath
          : authorizeEndpointPath // ignore: cast_nullable_to_non_nullable
              as String,
      tokenEndpointPath: null == tokenEndpointPath
          ? _self.tokenEndpointPath
          : tokenEndpointPath // ignore: cast_nullable_to_non_nullable
              as String,
      webViewUserAgent: freezed == webViewUserAgent
          ? _self.webViewUserAgent
          : webViewUserAgent // ignore: cast_nullable_to_non_nullable
              as String?,
      webViewJavaScriptEnabled: null == webViewJavaScriptEnabled
          ? _self.webViewJavaScriptEnabled
          : webViewJavaScriptEnabled // ignore: cast_nullable_to_non_nullable
              as bool,
      webViewCookieEnabled: null == webViewCookieEnabled
          ? _self.webViewCookieEnabled
          : webViewCookieEnabled // ignore: cast_nullable_to_non_nullable
              as bool,
      webViewCustomSettings: freezed == webViewCustomSettings
          ? _self.webViewCustomSettings
          : webViewCustomSettings // ignore: cast_nullable_to_non_nullable
              as InAppWebViewSettings?,
    ));
  }
}

/// Adds pattern-matching-related methods to [WillIdConfig].
extension WillIdConfigPatterns on WillIdConfig {
  /// A variant of `map` that fallback to returning `orElse`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>(
    TResult Function(_WillIdConfig value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WillIdConfig() when $default != null:
        return $default(_that);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// Callbacks receives the raw object, upcasted.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case final Subclass2 value:
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult map<TResult extends Object?>(
    TResult Function(_WillIdConfig value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WillIdConfig():
        return $default(_that);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `map` that fallback to returning `null`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>(
    TResult? Function(_WillIdConfig value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WillIdConfig() when $default != null:
        return $default(_that);
      case _:
        return null;
    }
  }

  /// A variant of `when` that fallback to an `orElse` callback.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>(
    TResult Function(
            String clientId,
            String redirectUri,
            String authBaseUrl,
            String apiBaseUrl,
            List<String> scopes,
            String authorizeEndpointPath,
            String tokenEndpointPath,
            String? webViewUserAgent,
            bool webViewJavaScriptEnabled,
            bool webViewCookieEnabled,
            InAppWebViewSettings? webViewCustomSettings)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WillIdConfig() when $default != null:
        return $default(
            _that.clientId,
            _that.redirectUri,
            _that.authBaseUrl,
            _that.apiBaseUrl,
            _that.scopes,
            _that.authorizeEndpointPath,
            _that.tokenEndpointPath,
            _that.webViewUserAgent,
            _that.webViewJavaScriptEnabled,
            _that.webViewCookieEnabled,
            _that.webViewCustomSettings);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// As opposed to `map`, this offers destructuring.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case Subclass2(:final field2):
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult when<TResult extends Object?>(
    TResult Function(
            String clientId,
            String redirectUri,
            String authBaseUrl,
            String apiBaseUrl,
            List<String> scopes,
            String authorizeEndpointPath,
            String tokenEndpointPath,
            String? webViewUserAgent,
            bool webViewJavaScriptEnabled,
            bool webViewCookieEnabled,
            InAppWebViewSettings? webViewCustomSettings)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WillIdConfig():
        return $default(
            _that.clientId,
            _that.redirectUri,
            _that.authBaseUrl,
            _that.apiBaseUrl,
            _that.scopes,
            _that.authorizeEndpointPath,
            _that.tokenEndpointPath,
            _that.webViewUserAgent,
            _that.webViewJavaScriptEnabled,
            _that.webViewCookieEnabled,
            _that.webViewCustomSettings);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `when` that fallback to returning `null`
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>(
    TResult? Function(
            String clientId,
            String redirectUri,
            String authBaseUrl,
            String apiBaseUrl,
            List<String> scopes,
            String authorizeEndpointPath,
            String tokenEndpointPath,
            String? webViewUserAgent,
            bool webViewJavaScriptEnabled,
            bool webViewCookieEnabled,
            InAppWebViewSettings? webViewCustomSettings)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WillIdConfig() when $default != null:
        return $default(
            _that.clientId,
            _that.redirectUri,
            _that.authBaseUrl,
            _that.apiBaseUrl,
            _that.scopes,
            _that.authorizeEndpointPath,
            _that.tokenEndpointPath,
            _that.webViewUserAgent,
            _that.webViewJavaScriptEnabled,
            _that.webViewCookieEnabled,
            _that.webViewCustomSettings);
      case _:
        return null;
    }
  }
}

/// @nodoc

class _WillIdConfig extends WillIdConfig {
  const _WillIdConfig(
      {required this.clientId,
      required this.redirectUri,
      this.authBaseUrl = 'https://devwill.net',
      this.apiBaseUrl = 'https://api.devwill.net',
      List<String> scopes = const ['openid', 'profile', 'email'],
      this.authorizeEndpointPath = '/oauth/authorize',
      this.tokenEndpointPath = '/oauth/token',
      this.webViewUserAgent,
      this.webViewJavaScriptEnabled = true,
      this.webViewCookieEnabled = true,
      this.webViewCustomSettings})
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

  /// OAuth2認可エンドポイントのパス（デフォルト: '/oauth/authorize'）
  @override
  @JsonKey()
  final String authorizeEndpointPath;

  /// トークンエンドポイントのパス（デフォルト: '/oauth/token'）
  ///
  /// Will ID サーバーの構成に応じて変更可能。
  @override
  @JsonKey()
  final String tokenEndpointPath;

  /// InAppWebView の User-Agent カスタマイズ（null でデフォルト）
  @override
  final String? webViewUserAgent;

  /// InAppWebView で JavaScript を有効にするか（デフォルト: true）
  @override
  @JsonKey()
  final bool webViewJavaScriptEnabled;

  /// InAppWebView で Cookie を有効にするか（デフォルト: true）
  @override
  @JsonKey()
  final bool webViewCookieEnabled;

  /// InAppWebView のカスタム設定（上級者向け）
  @override
  final InAppWebViewSettings? webViewCustomSettings;

  /// Create a copy of WillIdConfig
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$WillIdConfigCopyWith<_WillIdConfig> get copyWith =>
      __$WillIdConfigCopyWithImpl<_WillIdConfig>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _WillIdConfig &&
            (identical(other.clientId, clientId) ||
                other.clientId == clientId) &&
            (identical(other.redirectUri, redirectUri) ||
                other.redirectUri == redirectUri) &&
            (identical(other.authBaseUrl, authBaseUrl) ||
                other.authBaseUrl == authBaseUrl) &&
            (identical(other.apiBaseUrl, apiBaseUrl) ||
                other.apiBaseUrl == apiBaseUrl) &&
            const DeepCollectionEquality().equals(other.scopes, _scopes) &&
            (identical(other.authorizeEndpointPath, authorizeEndpointPath) ||
                other.authorizeEndpointPath == authorizeEndpointPath) &&
            (identical(other.tokenEndpointPath, tokenEndpointPath) ||
                other.tokenEndpointPath == tokenEndpointPath) &&
            (identical(other.webViewUserAgent, webViewUserAgent) ||
                other.webViewUserAgent == webViewUserAgent) &&
            (identical(
                    other.webViewJavaScriptEnabled, webViewJavaScriptEnabled) ||
                other.webViewJavaScriptEnabled == webViewJavaScriptEnabled) &&
            (identical(other.webViewCookieEnabled, webViewCookieEnabled) ||
                other.webViewCookieEnabled == webViewCookieEnabled) &&
            (identical(other.webViewCustomSettings, webViewCustomSettings) ||
                other.webViewCustomSettings == webViewCustomSettings));
  }

  @override
  int get hashCode {
    return Object.hash(
        runtimeType,
        clientId,
        redirectUri,
        authBaseUrl,
        apiBaseUrl,
        const DeepCollectionEquality().hash(_scopes),
        authorizeEndpointPath,
        tokenEndpointPath,
        webViewUserAgent,
        webViewJavaScriptEnabled,
        webViewCookieEnabled,
        webViewCustomSettings);
  }

  @override
  String toString() {
    return 'WillIdConfig(clientId: $clientId, redirectUri: $redirectUri, authBaseUrl: $authBaseUrl, apiBaseUrl: $apiBaseUrl, scopes: $scopes, authorizeEndpointPath: $authorizeEndpointPath, tokenEndpointPath: $tokenEndpointPath, webViewUserAgent: $webViewUserAgent, webViewJavaScriptEnabled: $webViewJavaScriptEnabled, webViewCookieEnabled: $webViewCookieEnabled, webViewCustomSettings: $webViewCustomSettings)';
  }
}

/// @nodoc
abstract mixin class _$WillIdConfigCopyWith<$Res>
    implements $WillIdConfigCopyWith<$Res> {
  factory _$WillIdConfigCopyWith(
          _WillIdConfig value, $Res Function(_WillIdConfig) _then) =
      __$WillIdConfigCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String clientId,
      String redirectUri,
      String authBaseUrl,
      String apiBaseUrl,
      List<String> scopes,
      String authorizeEndpointPath,
      String tokenEndpointPath,
      String? webViewUserAgent,
      bool webViewJavaScriptEnabled,
      bool webViewCookieEnabled,
      InAppWebViewSettings? webViewCustomSettings});
}

/// @nodoc
class __$WillIdConfigCopyWithImpl<$Res>
    implements _$WillIdConfigCopyWith<$Res> {
  __$WillIdConfigCopyWithImpl(this._self, this._then);

  final _WillIdConfig _self;
  final $Res Function(_WillIdConfig) _then;

  /// Create a copy of WillIdConfig
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? clientId = null,
    Object? redirectUri = null,
    Object? authBaseUrl = null,
    Object? apiBaseUrl = null,
    Object? scopes = null,
    Object? authorizeEndpointPath = null,
    Object? tokenEndpointPath = null,
    Object? webViewUserAgent = freezed,
    Object? webViewJavaScriptEnabled = null,
    Object? webViewCookieEnabled = null,
    Object? webViewCustomSettings = freezed,
  }) {
    return _then(_WillIdConfig(
      clientId: null == clientId
          ? _self.clientId
          : clientId // ignore: cast_nullable_to_non_nullable
              as String,
      redirectUri: null == redirectUri
          ? _self.redirectUri
          : redirectUri // ignore: cast_nullable_to_non_nullable
              as String,
      authBaseUrl: null == authBaseUrl
          ? _self.authBaseUrl
          : authBaseUrl // ignore: cast_nullable_to_non_nullable
              as String,
      apiBaseUrl: null == apiBaseUrl
          ? _self.apiBaseUrl
          : apiBaseUrl // ignore: cast_nullable_to_non_nullable
              as String,
      scopes: null == scopes
          ? _self._scopes
          : scopes // ignore: cast_nullable_to_non_nullable
              as List<String>,
      authorizeEndpointPath: null == authorizeEndpointPath
          ? _self.authorizeEndpointPath
          : authorizeEndpointPath // ignore: cast_nullable_to_non_nullable
              as String,
      tokenEndpointPath: null == tokenEndpointPath
          ? _self.tokenEndpointPath
          : tokenEndpointPath // ignore: cast_nullable_to_non_nullable
              as String,
      webViewUserAgent: freezed == webViewUserAgent
          ? _self.webViewUserAgent
          : webViewUserAgent // ignore: cast_nullable_to_non_nullable
              as String?,
      webViewJavaScriptEnabled: null == webViewJavaScriptEnabled
          ? _self.webViewJavaScriptEnabled
          : webViewJavaScriptEnabled // ignore: cast_nullable_to_non_nullable
              as bool,
      webViewCookieEnabled: null == webViewCookieEnabled
          ? _self.webViewCookieEnabled
          : webViewCookieEnabled // ignore: cast_nullable_to_non_nullable
              as bool,
      webViewCustomSettings: freezed == webViewCustomSettings
          ? _self.webViewCustomSettings
          : webViewCustomSettings // ignore: cast_nullable_to_non_nullable
              as InAppWebViewSettings?,
    ));
  }
}

// dart format on
