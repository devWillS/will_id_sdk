// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'will_id_user.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$WillIdUserImpl _$$WillIdUserImplFromJson(Map<String, dynamic> json) =>
    _$WillIdUserImpl(
      sub: json['sub'] as String,
      email: json['email'] as String?,
      emailVerified: json['email_verified'] as bool? ?? false,
      name: json['name'] as String?,
      nickname: json['nickname'] as String?,
      picture: json['picture'] as String?,
      updatedAt: (json['updated_at'] as num?)?.toInt(),
    );

Map<String, dynamic> _$$WillIdUserImplToJson(_$WillIdUserImpl instance) =>
    <String, dynamic>{
      'sub': instance.sub,
      'email': instance.email,
      'email_verified': instance.emailVerified,
      'name': instance.name,
      'nickname': instance.nickname,
      'picture': instance.picture,
      'updated_at': instance.updatedAt,
    };
