import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// OAuth2 PKCE（Proof Key for Code Exchange）ヘルパー（非公開）
///
/// RFC 7636に準拠したcode_verifierとcode_challengeを生成する
class PkceHelper {
  PkceHelper._();

  static const _chars =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';

  /// code_verifierを生成する（43〜128文字のランダム文字列）
  static String generateCodeVerifier({int length = 64}) {
    assert(length >= 43 && length <= 128, 'length must be between 43 and 128');
    final rng = Random.secure();
    return List.generate(length, (_) => _chars[rng.nextInt(_chars.length)])
        .join();
  }

  /// code_challengeを生成する（S256方式）
  ///
  /// code_challenge = BASE64URL(SHA256(ASCII(code_verifier)))
  static String generateCodeChallenge(String codeVerifier) {
    final bytes = utf8.encode(codeVerifier);
    final digest = sha256.convert(bytes);
    return _base64UrlEncode(Uint8List.fromList(digest.bytes));
  }

  /// code_challenge_method
  static const String challengeMethod = 'S256';

  /// 暗号学的に安全なstateパラメータを生成する（CSRF対策）
  static String generateState({int length = 32}) {
    final rng = Random.secure();
    final bytes = List<int>.generate(length, (_) => rng.nextInt(256));
    return _base64UrlEncode(Uint8List.fromList(bytes));
  }

  static String _base64UrlEncode(Uint8List bytes) {
    return base64Url.encode(bytes).replaceAll('=', '');
  }
}
