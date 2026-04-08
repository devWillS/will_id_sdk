// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'will_id_auth_notifier.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

/// @nodoc
mixin _$WillIdAuthState {
  WillIdAuthStatus get status => throw _privateConstructorUsedError;
  AppSession? get session => throw _privateConstructorUsedError;
  AuthException? get error => throw _privateConstructorUsedError;

  /// Create a copy of WillIdAuthState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $WillIdAuthStateCopyWith<WillIdAuthState> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $WillIdAuthStateCopyWith<$Res> {
  factory $WillIdAuthStateCopyWith(
          WillIdAuthState value, $Res Function(WillIdAuthState) then) =
      _$WillIdAuthStateCopyWithImpl<$Res, WillIdAuthState>;
  @useResult
  $Res call(
      {WillIdAuthStatus status, AppSession? session, AuthException? error});
}

/// @nodoc
class _$WillIdAuthStateCopyWithImpl<$Res, $Val extends WillIdAuthState>
    implements $WillIdAuthStateCopyWith<$Res> {
  _$WillIdAuthStateCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of WillIdAuthState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? status = null,
    Object? session = freezed,
    Object? error = freezed,
  }) {
    return _then(_value.copyWith(
      status: null == status
          ? _value.status
          : status // ignore: cast_nullable_to_non_nullable
              as WillIdAuthStatus,
      session: freezed == session
          ? _value.session
          : session // ignore: cast_nullable_to_non_nullable
              as AppSession?,
      error: freezed == error
          ? _value.error
          : error // ignore: cast_nullable_to_non_nullable
              as AuthException?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$WillIdAuthStateImplCopyWith<$Res>
    implements $WillIdAuthStateCopyWith<$Res> {
  factory _$$WillIdAuthStateImplCopyWith(_$WillIdAuthStateImpl value,
          $Res Function(_$WillIdAuthStateImpl) then) =
      __$$WillIdAuthStateImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {WillIdAuthStatus status, AppSession? session, AuthException? error});
}

/// @nodoc
class __$$WillIdAuthStateImplCopyWithImpl<$Res>
    extends _$WillIdAuthStateCopyWithImpl<$Res, _$WillIdAuthStateImpl>
    implements _$$WillIdAuthStateImplCopyWith<$Res> {
  __$$WillIdAuthStateImplCopyWithImpl(
      _$WillIdAuthStateImpl _value, $Res Function(_$WillIdAuthStateImpl) _then)
      : super(_value, _then);

  /// Create a copy of WillIdAuthState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? status = null,
    Object? session = freezed,
    Object? error = freezed,
  }) {
    return _then(_$WillIdAuthStateImpl(
      status: null == status
          ? _value.status
          : status // ignore: cast_nullable_to_non_nullable
              as WillIdAuthStatus,
      session: freezed == session
          ? _value.session
          : session // ignore: cast_nullable_to_non_nullable
              as AppSession?,
      error: freezed == error
          ? _value.error
          : error // ignore: cast_nullable_to_non_nullable
              as AuthException?,
    ));
  }
}

/// @nodoc

class _$WillIdAuthStateImpl implements _WillIdAuthState {
  const _$WillIdAuthStateImpl(
      {this.status = WillIdAuthStatus.initial, this.session, this.error});

  @override
  @JsonKey()
  final WillIdAuthStatus status;
  @override
  final AppSession? session;
  @override
  final AuthException? error;

  @override
  String toString() {
    return 'WillIdAuthState(status: $status, session: $session, error: $error)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$WillIdAuthStateImpl &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.session, session) || other.session == session) &&
            (identical(other.error, error) || other.error == error));
  }

  @override
  int get hashCode => Object.hash(runtimeType, status, session, error);

  /// Create a copy of WillIdAuthState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$WillIdAuthStateImplCopyWith<_$WillIdAuthStateImpl> get copyWith =>
      __$$WillIdAuthStateImplCopyWithImpl<_$WillIdAuthStateImpl>(
          this, _$identity);
}

abstract class _WillIdAuthState implements WillIdAuthState {
  const factory _WillIdAuthState(
      {final WillIdAuthStatus status,
      final AppSession? session,
      final AuthException? error}) = _$WillIdAuthStateImpl;

  @override
  WillIdAuthStatus get status;
  @override
  AppSession? get session;
  @override
  AuthException? get error;

  /// Create a copy of WillIdAuthState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$WillIdAuthStateImplCopyWith<_$WillIdAuthStateImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
