import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/app_session.dart';
import 'auth_exception.dart';

/// アプリ固有セッション（バックエンドトークン）の永続化
///
/// tcg_verse の SharedPreferenceManager に合わせたキー分離保存方式を採用。
/// flutter_secure_storage を使用するため平文保存より安全。
///
/// キー構成:
/// - `auth_token`      : token 文字列
/// - `auth_token_type` : tokenType 文字列
/// - `auth_user`       : user JSON 文字列（will_id_linked を含む）
class AppSessionStorage {
  AppSessionStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock,
              ),
            );

  final FlutterSecureStorage _storage;

  // 新形式キー（tcg_verse の SharedPreferenceManager に合わせたキー名）
  static const _keyToken = 'auth_token';
  static const _keyTokenType = 'auth_token_type';
  static const _keyUser = 'auth_user';

  // 旧形式キー（移行用）
  static const _keyLegacySession = 'will_id_app_session';

  /// セッションを保存する
  Future<void> saveSession(AppSession session) async {
    try {
      await Future.wait([
        _storage.write(key: _keyToken, value: session.token),
        _storage.write(key: _keyTokenType, value: session.tokenType),
        _storage.write(
          key: _keyUser,
          value: session.user != null ? jsonEncode(session.user) : null,
        ),
      ]);
    } catch (e) {
      throw StorageException('セッションの保存に失敗しました: $e');
    }
  }

  /// 保存されているセッションを読み込む
  ///
  /// 旧形式（単一JSON）が存在する場合は移行して新形式で保存する。
  Future<AppSession?> loadSession() async {
    try {
      // 旧形式からの移行チェック
      final legacyRaw = await _storage.read(key: _keyLegacySession);
      if (legacyRaw != null) {
        return await _migrateLegacySession(legacyRaw);
      }

      final token = await _storage.read(key: _keyToken);
      if (token == null) return null;

      final tokenType =
          await _storage.read(key: _keyTokenType) ?? 'Bearer';
      final userRaw = await _storage.read(key: _keyUser);
      final user = userRaw != null
          ? jsonDecode(userRaw) as Map<String, dynamic>
          : null;

      final willIdLinked = user?['will_id_linked'] as bool? ?? false;

      return AppSession(
        token: token,
        tokenType: tokenType,
        user: user,
        willIdLinked: willIdLinked,
      );
    } catch (e) {
      throw StorageException('セッションの読み込みに失敗しました: $e');
    }
  }

  /// 保存されているセッションを削除する
  Future<void> clearSession() async {
    try {
      await Future.wait([
        _storage.delete(key: _keyToken),
        _storage.delete(key: _keyTokenType),
        _storage.delete(key: _keyUser),
        _storage.delete(key: _keyLegacySession),
      ]);
    } catch (e) {
      throw StorageException('セッションの削除に失敗しました: $e');
    }
  }

  /// セッションが保存されているかどうか
  Future<bool> hasSession() async {
    try {
      final token = await _storage.read(key: _keyToken);
      if (token != null) return true;
      // 旧形式チェック
      final legacy = await _storage.read(key: _keyLegacySession);
      return legacy != null;
    } catch (e) {
      return false;
    }
  }

  /// 旧形式セッションを新形式に移行する
  Future<AppSession?> _migrateLegacySession(String legacyRaw) async {
    try {
      final json = jsonDecode(legacyRaw) as Map<String, dynamic>;
      final session = AppSession.fromJson(json);
      // 新形式で保存
      await saveSession(session);
      // 旧キーを削除
      await _storage.delete(key: _keyLegacySession);
      return session;
    } catch (e) {
      // 移行失敗時は旧キーも削除して null を返す
      await _storage.delete(key: _keyLegacySession);
      return null;
    }
  }
}
