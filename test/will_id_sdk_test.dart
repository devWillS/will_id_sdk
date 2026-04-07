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
      expect(config.authBaseUrl, 'https://devwill.net');
      expect(config.scopes, ['openid', 'profile', 'email']);
      expect(config.tokenEndpointPath, '/oauth2/token');
      expect(config.authorizeEndpointPath, '/oauth2/authorize');
      expect(config.webViewJavaScriptEnabled, true);
      expect(config.webViewCookieEnabled, true);
    });

    test('カスタム値を設定できる', () {
      const config = WillIdConfig(
        clientId: 'my-client',
        redirectUri: 'myapp://callback',
        authBaseUrl: 'https://staging-id.will.co.jp',
        scopes: ['openid', 'profile'],
        tokenEndpointPath: '/oauth/token',
      );
      expect(config.authBaseUrl, 'https://staging-id.will.co.jp');
      expect(config.scopes, ['openid', 'profile']);
      expect(config.tokenEndpointPath, '/oauth/token');
    });

    test('authorizeUrl が正しく生成される', () {
      const config = WillIdConfig(
        clientId: 'test',
        redirectUri: 'myapp://callback',
        authBaseUrl: 'https://devwill.net',
        authorizeEndpointPath: '/oauth2/authorize',
      );
      expect(config.authorizeUrl, 'https://devwill.net/oauth2/authorize');
    });

    test('tokenUrl が正しく生成される', () {
      const config = WillIdConfig(
        clientId: 'test',
        redirectUri: 'myapp://callback',
        authBaseUrl: 'https://devwill.net',
        tokenEndpointPath: '/oauth2/token',
      );
      expect(config.tokenUrl, 'https://devwill.net/oauth2/token');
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

      const tokenError = TokenExchangeException(statusCode: 400);
      expect(tokenError.statusCode, 400);

      const missingToken = MissingIdTokenException();
      expect(missingToken.message, 'id_token not found in token response');

      const backendError = BackendAuthException(statusCode: 500);
      expect(backendError.statusCode, 500);

      const alreadyLinked = AlreadyLinkedException();
      expect(alreadyLinked.message, isNotEmpty);

      const timeout = AuthorizationTimeoutException();
      expect(timeout.message, 'Authorization timed out');

      const networkError = NetworkException(message: 'connection refused');
      expect(networkError.message, 'connection refused');
    });

    test('TokenExchangeException が responseBody を保持する', () {
      const e = TokenExchangeException(
        statusCode: 400,
        responseBody: '{"error":"invalid_grant"}',
      );
      expect(e.statusCode, 400);
      expect(e.responseBody, '{"error":"invalid_grant"}');
    });
  });

  group('AppSession', () {
    test('fromJson が willIdLinked を正しく読み込む', () {
      final session = AppSession.fromJson({
        'token': 'test-token',
        'token_type': 'Bearer',
        'user': {'id': 1, 'name': 'Test', 'will_id_linked': true},
      });
      expect(session.token, 'test-token');
      expect(session.willIdLinked, true);
    });

    test('fromJson で will_id_linked が未指定の場合は false', () {
      final session = AppSession.fromJson({
        'token': 'test-token',
        'token_type': 'Bearer',
        'user': {'id': 1, 'name': 'Test'},
      });
      expect(session.willIdLinked, false);
    });

    test('fromJson で user が null の場合は willIdLinked が false', () {
      final session = AppSession.fromJson({
        'token': 'test-token',
        'token_type': 'Bearer',
      });
      expect(session.willIdLinked, false);
    });

    test('copyWith で willIdLinked を更新できる', () {
      const session = AppSession(
        token: 'test-token',
        willIdLinked: false,
      );
      final updated = session.copyWith(willIdLinked: true);
      expect(updated.token, 'test-token');
      expect(updated.willIdLinked, true);
    });

    test('authorizationHeader が正しく返る', () {
      const session = AppSession(
        token: 'abc123',
        tokenType: 'Bearer',
      );
      expect(session.authorizationHeader, 'Bearer abc123');
    });
  });

  group('WillIdAuthResult', () {
    test('フィールドが正しく設定される', () {
      const result = WillIdAuthResult(
        code: 'auth-code-123',
        codeVerifier: 'verifier-xyz',
      );
      expect(result.code, 'auth-code-123');
      expect(result.codeVerifier, 'verifier-xyz');
    });
  });

  group('WillIdAuthState', () {
    test('デフォルト状態は initial', () {
      const state = WillIdAuthState();
      expect(state.status, WillIdAuthStatus.initial);
      expect(state.session, isNull);
      expect(state.error, isNull);
    });

    test('copyWith で status を変更できる', () {
      const state = WillIdAuthState();
      final updated = state.copyWith(status: WillIdAuthStatus.authenticated);
      expect(updated.status, WillIdAuthStatus.authenticated);
      expect(updated.session, isNull);
    });

    test('copyWith で session と error を設定できる', () {
      const session = AppSession(token: 'tok', willIdLinked: true);
      const error = NoSessionException();
      const state = WillIdAuthState();
      final updated = state.copyWith(session: session, error: error);
      expect(updated.session?.token, 'tok');
      expect(updated.error, isA<NoSessionException>());
    });
  });
}
