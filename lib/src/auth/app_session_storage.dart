import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/app_session.dart';
import 'auth_exception.dart';

/// アプリ固有セッション（バックエンドトークン）の永続化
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

  static const _keySession = 'will_id_app_session';

  /// セッションを保存する
  Future<void> saveSession(AppSession session) async {
    try {
      await _storage.write(key: _keySession, value: session.encode());
    } catch (e) {
      throw StorageException('セッションの保存に失敗しました: $e');
    }
  }

  /// 保存されているセッションを読み込む
  Future<AppSession?> loadSession() async {
    try {
      final raw = await _storage.read(key: _keySession);
      if (raw == null) return null;
      return AppSession.decode(raw);
    } catch (e) {
      throw StorageException('セッションの読み込みに失敗しました: $e');
    }
  }

  /// 保存されているセッションを削除する
  Future<void> clearSession() async {
    try {
      await _storage.delete(key: _keySession);
    } catch (e) {
      throw StorageException('セッションの削除に失敗しました: $e');
    }
  }

  /// セッションが保存されているかどうか
  Future<bool> hasSession() async {
    try {
      final value = await _storage.read(key: _keySession);
      return value != null;
    } catch (e) {
      return false;
    }
  }
}
