// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'will_id_auth_notifier.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$WillIdAuthState {
  WillIdAuthStatus get status;
  AppSession? get session;
  AuthException? get error;

  /// Create a copy of WillIdAuthState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $WillIdAuthStateCopyWith<WillIdAuthState> get copyWith =>
      _$WillIdAuthStateCopyWithImpl<WillIdAuthState>(
          this as WillIdAuthState, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as WillIdAuthState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is WillIdAuthState &&
            (identical(other.status, _this.status) ||
                other.status == _this.status) &&
            (identical(other.session, _this.session) ||
                other.session == _this.session) &&
            (identical(other.error, _this.error) ||
                other.error == _this.error));
  }

  @override
  int get hashCode {
    final _this = this as WillIdAuthState;
    return Object.hash(runtimeType, _this.status, _this.session, _this.error);
  }

  @override
  String toString() {
    final _this = this as WillIdAuthState;
    return 'WillIdAuthState(status: ${_this.status}, session: ${_this.session}, error: ${_this.error})';
  }
}

/// @nodoc
abstract mixin class $WillIdAuthStateCopyWith<$Res> {
  factory $WillIdAuthStateCopyWith(
          WillIdAuthState value, $Res Function(WillIdAuthState) _then) =
      _$WillIdAuthStateCopyWithImpl;
  @useResult
  $Res call(
      {WillIdAuthStatus status, AppSession? session, AuthException? error});
}

/// @nodoc
class _$WillIdAuthStateCopyWithImpl<$Res>
    implements $WillIdAuthStateCopyWith<$Res> {
  _$WillIdAuthStateCopyWithImpl(this._self, this._then);

  final WillIdAuthState _self;
  final $Res Function(WillIdAuthState) _then;

  /// Create a copy of WillIdAuthState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? status = null,
    Object? session = freezed,
    Object? error = freezed,
  }) {
    return _then(WillIdAuthState(
      status: null == status
          ? _self.status
          : status // ignore: cast_nullable_to_non_nullable
              as WillIdAuthStatus,
      session: freezed == session
          ? _self.session
          : session // ignore: cast_nullable_to_non_nullable
              as AppSession?,
      error: freezed == error
          ? _self.error
          : error // ignore: cast_nullable_to_non_nullable
              as AuthException?,
    ));
  }
}

/// Adds pattern-matching-related methods to [WillIdAuthState].
extension WillIdAuthStatePatterns on WillIdAuthState {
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
    TResult Function(_WillIdAuthState value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WillIdAuthState() when $default != null:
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
    TResult Function(_WillIdAuthState value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WillIdAuthState():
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
    TResult? Function(_WillIdAuthState value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WillIdAuthState() when $default != null:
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
            WillIdAuthStatus status, AppSession? session, AuthException? error)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WillIdAuthState() when $default != null:
        return $default(_that.status, _that.session, _that.error);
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
            WillIdAuthStatus status, AppSession? session, AuthException? error)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WillIdAuthState():
        return $default(_that.status, _that.session, _that.error);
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
            WillIdAuthStatus status, AppSession? session, AuthException? error)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WillIdAuthState() when $default != null:
        return $default(_that.status, _that.session, _that.error);
      case _:
        return null;
    }
  }
}

/// @nodoc

class _WillIdAuthState implements WillIdAuthState {
  const _WillIdAuthState(
      {this.status = WillIdAuthStatus.initial, this.session, this.error});

  @override
  @JsonKey()
  final WillIdAuthStatus status;
  @override
  final AppSession? session;
  @override
  final AuthException? error;

  /// Create a copy of WillIdAuthState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$WillIdAuthStateCopyWith<_WillIdAuthState> get copyWith =>
      __$WillIdAuthStateCopyWithImpl<_WillIdAuthState>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _WillIdAuthState &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.session, session) || other.session == session) &&
            (identical(other.error, error) || other.error == error));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, status, session, error);
  }

  @override
  String toString() {
    return 'WillIdAuthState(status: $status, session: $session, error: $error)';
  }
}

/// @nodoc
abstract mixin class _$WillIdAuthStateCopyWith<$Res>
    implements $WillIdAuthStateCopyWith<$Res> {
  factory _$WillIdAuthStateCopyWith(
          _WillIdAuthState value, $Res Function(_WillIdAuthState) _then) =
      __$WillIdAuthStateCopyWithImpl;
  @override
  @useResult
  $Res call(
      {WillIdAuthStatus status, AppSession? session, AuthException? error});
}

/// @nodoc
class __$WillIdAuthStateCopyWithImpl<$Res>
    implements _$WillIdAuthStateCopyWith<$Res> {
  __$WillIdAuthStateCopyWithImpl(this._self, this._then);

  final _WillIdAuthState _self;
  final $Res Function(_WillIdAuthState) _then;

  /// Create a copy of WillIdAuthState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? status = null,
    Object? session = freezed,
    Object? error = freezed,
  }) {
    return _then(_WillIdAuthState(
      status: null == status
          ? _self.status
          : status // ignore: cast_nullable_to_non_nullable
              as WillIdAuthStatus,
      session: freezed == session
          ? _self.session
          : session // ignore: cast_nullable_to_non_nullable
              as AppSession?,
      error: freezed == error
          ? _self.error
          : error // ignore: cast_nullable_to_non_nullable
              as AuthException?,
    ));
  }
}

// dart format on
