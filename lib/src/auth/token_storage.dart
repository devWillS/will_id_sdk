import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/auth_token.dart';
import 'auth_exception.dart';

/// flutter_secure_storageを使ったトークンの永続化（非公開）
class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock,
              ),
            );

  final FlutterSecureStorage _storage;

  static const _keyAccessToken = 'will_id_access_token';
  static const _keyRefreshToken = 'will_id_refresh_token';
  static const _keyIdToken = 'will_id_id_token';
  static const _keyTokenJson = 'will_id_token_json';

  /// トークンを保存する
  Future<void> saveToken(AuthToken token) async {
    try {
      final json = {
        'access_token': token.accessToken,
        if (token.refreshToken != null) 'refresh_token': token.refreshToken,
        if (token.idToken != null) 'id_token': token.idToken,
        'token_type': token.tokenType,
        if (token.expiresIn != null) 'expires_in': token.expiresIn,
        'issued_at': (token.issuedAt ?? DateTime.now()).toIso8601String(),
      };
      await _storage.write(
        key: _keyTokenJson,
        value: jsonEncode(json),
      );
    } catch (e) {
      throw StorageException('トークンの保存に失敗しました: $e');
    }
  }

  /// 保存されているトークンを読み込む
  Future<AuthToken?> loadToken() async {
    try {
      final raw = await _storage.read(key: _keyTokenJson);
      if (raw == null) return null;

      final json = jsonDecode(raw) as Map<String, dynamic>;
      final issuedAtStr = json['issued_at'] as String?;

      return AuthToken(
        accessToken: json['access_token'] as String,
        refreshToken: json['refresh_token'] as String?,
        idToken: json['id_token'] as String?,
        tokenType: json['token_type'] as String? ?? 'Bearer',
        expiresIn: json['expires_in'] as int?,
        issuedAt:
            issuedAtStr != null ? DateTime.parse(issuedAtStr) : null,
      );
    } catch (e) {
      throw StorageException('トークンの読み込みに失敗しました: $e');
    }
  }

  /// 保存されているトークンをすべて削除する
  Future<void> clearToken() async {
    try {
      await Future.wait([
        _storage.delete(key: _keyTokenJson),
        _storage.delete(key: _keyAccessToken),
        _storage.delete(key: _keyRefreshToken),
        _storage.delete(key: _keyIdToken),
      ]);
    } catch (e) {
      throw StorageException('トークンの削除に失敗しました: $e');
    }
  }

  /// トークンが保存されているかどうか
  Future<bool> hasToken() async {
    try {
      final value = await _storage.read(key: _keyTokenJson);
      return value != null;
    } catch (e) {
      return false;
    }
  }
}
