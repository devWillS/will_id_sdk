// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'supporter_status.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$SupporterStatusImpl _$$SupporterStatusImplFromJson(
        Map<String, dynamic> json) =>
    _$SupporterStatusImpl(
      isSupporter: json['is_supporter'] as bool? ?? false,
      planName: json['plan_name'] as String?,
      startedAt: json['started_at'] == null
          ? null
          : DateTime.parse(json['started_at'] as String),
      expiresAt: json['expires_at'] == null
          ? null
          : DateTime.parse(json['expires_at'] as String),
    );

Map<String, dynamic> _$$SupporterStatusImplToJson(
        _$SupporterStatusImpl instance) =>
    <String, dynamic>{
      'is_supporter': instance.isSupporter,
      'plan_name': instance.planName,
      'started_at': instance.startedAt?.toIso8601String(),
      'expires_at': instance.expiresAt?.toIso8601String(),
    };
