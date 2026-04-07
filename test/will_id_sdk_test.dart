import 'package:flutter_test/flutter_test.dart';
import 'package:will_id_sdk/will_id_sdk.dart';

void main() {
  group('WillIdConfig', () {
    test('デフォルト値が正しく設定される', () {
      const config = WillIdConfig(
        clientId: 'test-client-id',
        redirectUri: 'myapp://auth/callback',
      );
      expect(config.clientId, 'test-client-id');
      expect(config.redirectUri, 'myapp://auth/callback');
      expect(config.authBaseUrl, 'https://id.will.co.jp');
      expect(config.apiBaseUrl, 'https://api.will.co.jp');
      expect(config.scopes, ['openid', 'profile', 'email']);
    });

    test('カスタム値を設定できる', () {
      const config = WillIdConfig(
        clientId: 'my-client',
        redirectUri: 'myapp://callback',
        authBaseUrl: 'https://staging-id.will.co.jp',
        scopes: ['openid', 'profile'],
      );
      expect(config.authBaseUrl, 'https://staging-id.will.co.jp');
      expect(config.scopes, ['openid', 'profile']);
    });
  });

  group('AuthToken', () {
    test('期限切れでないトークンはisExpiredがfalse', () {
      final token = AuthToken(
        accessToken: 'test-token',
        expiresIn: 3600,
        issuedAt: DateTime.now(),
      );
      expect(token.isExpired, isFalse);
    });

    test('期限切れトークンはisExpiredがtrue', () {
      final token = AuthToken(
        accessToken: 'test-token',
        expiresIn: 3600,
        issuedAt: DateTime.now().subtract(const Duration(hours: 2)),
      );
      expect(token.isExpired, isTrue);
    });

    test('expiresInがnullの場合はisExpiredがfalse', () {
      const token = AuthToken(accessToken: 'test-token');
      expect(token.isExpired, isFalse);
    });
  });

  group('AuthException', () {
    test('各例外クラスが正しいmessageを持つ', () {
      const cancelled = AuthCancelledException();
      expect(cancelled.message, isNotEmpty);

      const noSession = NoSessionException();
      expect(noSession.message, isNotEmpty);

      const serverError = AuthServerException(error: 'access_denied');
      expect(serverError.error, 'access_denied');

      const tokenError = TokenExchangeException('失敗', statusCode: 400);
      expect(tokenError.statusCode, 400);
    });
  });
}
