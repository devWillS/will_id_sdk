# 認証フロー詳細

will_id_sdk が実装する OAuth2 Authorization Code Flow with PKCE の仕組みと、各シナリオのシーケンス図を解説します。

---

## OAuth2 + PKCE とは

### 背景

モバイルアプリはブラウザとは異なり、クライアントシークレットを安全に保管できません。クライアントシークレットなしに認可コードを使う場合、コードを横取りされるリスクがあります。

**PKCE（Proof Key for Code Exchange, RFC 7636）** はこの問題を解決するための拡張仕様です。

### 仕組み

1. アプリがランダムな `code_verifier` を生成する
2. `code_verifier` の SHA-256ハッシュを `code_challenge` として認証サーバーに送る
3. 認証後、サーバーから `authorization_code` を受け取る
4. トークン交換時に `code_verifier` を提示する
5. サーバーが `code_verifier` と `code_challenge` を照合して正当性を確認する

コードを横取りされても `code_verifier` がわからなければトークンは取得できないため安全です。

---

## シーケンス図

### パターン1: 新規ログイン

```
アプリ                   Will ID認証サーバー
  |                           |
  |-- login() 呼び出し         |
  |                           |
  | [1] code_verifier を生成   |
  | [2] code_challenge = SHA256(code_verifier)
  | [3] state を生成（CSRF対策）|
  |                           |
  |-- 外部ブラウザを開く ------->|
  |   /oauth2/authorize        |
  |   ?response_type=code      |
  |   &client_id=xxx           |
  |   &redirect_uri=xxx        |
  |   &scope=openid profile email
  |   &code_challenge=xxx      |
  |   &code_challenge_method=S256
  |   &state=xxx               |
  |                           |
  |              [ユーザーがIDとパスワードを入力]
  |                           |
  |<-- カスタムスキームにリダイレクト
  |   yourapp://callback       |
  |   ?code=AUTHORIZATION_CODE |
  |   &state=xxx               |
  |                           |
  |-- handleRedirect() 呼び出し|
  | [4] state を検証           |
  |                           |
  |-- POST /oauth2/token ----->|
  |   grant_type=authorization_code
  |   code=AUTHORIZATION_CODE  |
  |   code_verifier=xxx        |
  |   client_id=xxx            |
  |   redirect_uri=xxx         |
  |                           |
  |         [5] サーバーが code_verifier と code_challenge を照合]
  |                           |
  |<-- 200 OK -----------------|
  |   access_token=xxx         |
  |   refresh_token=xxx        |
  |   id_token=xxx             |
  |   expires_in=3600          |
  |                           |
  | [6] トークンをキーチェーンに保存
  |                           |
  | login() が AuthToken を返す |
```

### パターン2: トークン自動リフレッシュ

`getValidToken()` がアクセストークンの期限切れを検知したとき自動的に実行されます。

```
アプリ                   Will ID認証サーバー
  |                           |
  |-- getValidToken() 呼び出し |
  |                           |
  | [1] キーチェーンからトークンを読み込む
  | [2] isExpired をチェック → 期限切れ（5分バッファ）
  |                           |
  |-- POST /oauth2/token ----->|
  |   grant_type=refresh_token |
  |   refresh_token=xxx        |
  |   client_id=xxx            |
  |                           |
  |<-- 200 OK -----------------|
  |   access_token=新しいトークン
  |   expires_in=3600          |
  |   refresh_token=新しいトークン（ローテーション時）
  |                           |
  | [3] 新しいトークンをキーチェーンに保存
  |                           |
  | 新しいアクセストークン文字列を返す
```

**リフレッシュトークンがない場合または失効している場合:**

```
  | isExpired → true, refreshToken == null
  |   → キーチェーンのトークンを削除
  |   → NoSessionException をスロー
  |   → アプリ側でログイン画面に誘導する
```

### パターン3: アプリ起動時のセッション復元

`authStateProvider` が初期化されるとき（アプリ起動時）に実行されます。

```
アプリ起動                       will_id_sdk
  |                                  |
  |-- authStateProvider が初期化される|
  |   restoreSession() を呼び出す     |
  |                                  |
  | [1] キーチェーンからトークンを読み込む
  |                                  |
  +-- トークンなし ------------------>|
  |                                  | null を返す
  |                                  | → AuthGate がログイン画面を表示
  |                                  |
  +-- トークンあり、有効期限内 ------->|
  |                                  | AuthToken をそのまま返す
  |                                  | → AuthGate がホーム画面を表示
  |                                  |
  +-- トークンあり、期限切れ ---------->|
  |   refreshToken あり              |
  |   |                             |
  |   +-- POST /oauth2/token ------->|
  |       grant_type=refresh_token   |
  |                                  |
  |   +<-- 200 OK ------------------|
  |       新しいトークン               |
  |       キーチェーンに保存           |
  |                                  | 新しい AuthToken を返す
  |                                  | → AuthGate がホーム画面を表示
  |                                  |
  +-- トークンあり、期限切れ ---------->|
      refreshToken なし              |
                                     | キーチェーンを削除
                                     | null を返す
                                     | → AuthGate がログイン画面を表示
```

### パターン4: WebView / カスタムUIフロー（直接トークン交換）

`buildAuthorizeRequest()` で認可URLを構築し、WebView等で開くパターンです。

```
アプリ                   Will ID認証サーバー
  |                           |
  |-- buildAuthorizeRequest() |
  |                           |
  | [1] code_verifier を生成   |
  | [2] code_challenge = SHA256(code_verifier)
  | [3] state を生成           |
  | → AuthorizeRequest を返す  |
  |                           |
  |-- WebView で認可URL を開く ->|
  |   /oauth/authorize         |
  |   ?response_type=code      |
  |   &client_id=xxx           |
  |   &...                     |
  |                           |
  |              [ユーザーがIDとパスワードを入力]
  |                           |
  |<-- リダイレクトURI を検出    |
  |   ?code=AUTHORIZATION_CODE |
  |   &state=xxx               |
  |                           |
  | [4] state を検証（アプリ側）  |
  |                           |
  |-- exchangeAuthCode() ----->|
  |   AuthCodeResult(code, codeVerifier)
  |                           |
  |   POST /oauth2/token ----->|
  |   grant_type=authorization_code
  |   code=AUTHORIZATION_CODE  |
  |   code_verifier=xxx        |
  |                           |
  |<-- 200 OK -----------------|
  |   access_token / refresh_token
  |                           |
  | [5] トークンをキーチェーンに保存
  | → AuthToken を返す         |
```

### パターン5: バックエンド仲介型フロー

自社バックエンドを経由してアプリ固有トークン（Sanctum等）を取得するパターンです。

```
アプリ            自社バックエンド        Will ID認証サーバー
  |                   |                      |
  |-- buildAuthorizeRequest()                |
  | → AuthorizeRequest を返す                 |
  |                                          |
  |-- WebView/ブラウザで認可URL を開く -------->|
  |                                          |
  |              [ユーザーがIDとパスワードを入力] |
  |                                          |
  |<-- ?code=AUTHORIZATION_CODE               |
  |                                          |
  |-- loginWithCode() -->|                    |
  |   POST /api/auth/willid/callback          |
  |   {code, code_verifier, redirect_uri, client_id, issuer}
  |                   |                      |
  |                   |-- JWT検証 or          |
  |                   |   トークン交換 ------->|
  |                   |                      |
  |                   |<-- ユーザー情報 -------|
  |                   |                      |
  |                   | [ユーザー検索/作成]     |
  |                   | [Sanctumトークン発行]   |
  |                   |                      |
  |<-- 200/201 -------|                      |
  |   {token, token_type, user}              |
  |                                          |
  | [AppSession として保存]                    |
  | → AppSession を返す                       |
```

**バックエンド仲介型フローの特徴:**

- アプリはWill IDサーバーと直接トークン交換を行わない
- バックエンドがJWT検証やユーザー作成/紐付けを担当
- 返されるトークンはアプリバックエンド固有（Sanctum等）
- `AppSession.token` をバックエンドAPIの `Authorization` ヘッダーに使用する

---

## トークンのライフサイクル

### アクセストークン

```
[取得] → [有効] → [期限切れ（issued_at + expires_in - 5分）] → [リフレッシュ] → [新しいトークンが有効]
                                                               ↓
                                                         [リフレッシュ失敗]
                                                               ↓
                                                         [セッション破棄]
                                                               ↓
                                                         [ログイン要求]
```

### 期限切れ判定のロジック

```dart
bool get isExpired {
  if (issuedAt == null || expiresIn == null) return false;
  final expiry = issuedAt!.add(Duration(seconds: expiresIn!));
  // 5分のバッファを設けてAPIエラーを防ぐ
  return DateTime.now().isAfter(expiry.subtract(const Duration(minutes: 5)));
}
```

5分バッファを設けることで、トークンの有効期限ギリギリにAPIリクエストして401が返るケースを防ぎます。

### 保存場所とセキュリティ

| プラットフォーム | 保存場所 | 暗号化 |
|---|---|---|
| iOS | Keychain（first_unlock アクセシビリティ） | OSが管理 |
| Android | EncryptedSharedPreferences | AES-256 |
| macOS | Keychain | OSが管理 |
| Linux | libsecret（Secret Service API） | OSが管理 |
| Windows | Windows Credential Locker | OSが管理 |

---

## エラーハンドリングの方針

### エラー分類と対応方針

| エラー | 分類 | 対応方針 |
|---|---|---|
| `AuthCancelledException` | ユーザー操作 | UIでは何もしない（ログインボタンを再表示） |
| `AuthServerException(error: "access_denied")` | ユーザー拒否 | 「認証が拒否されました」を表示 |
| `AuthServerException(error: "temporarily_unavailable")` | 一時的エラー | 「しばらく待ってから再試行」を表示 |
| `TokenExchangeException` | ネットワーク/サーバーエラー | リトライを促す |
| `TokenRefreshException` | セッション失効 | ログアウトしてログイン画面へ誘導 |
| `NoSessionException` | 状態エラー | ログイン画面へ誘導 |
| `PkceException` | セキュリティ | ログを記録し、ログイン画面へ誘導（CSRF攻撃の可能性を記録） |
| `LaunchUrlException` | 環境エラー | ブラウザの確認を促す |
| `StorageException` | デバイスエラー | 詳細をログに記録、再起動を促す |
| `ApiException(statusCode: 401)` | 認証エラー | ログアウトしてログイン画面へ誘導 |
| `ApiException` | ネットワーク/サーバーエラー | リトライを促す |

### セキュリティ上の注意点

- `PkceException` が発生した場合は CSRF 攻撃の可能性があります。エラーログにデバイス情報やタイムスタンプを記録することを推奨します。
- `AuthToken` の内容（特に `accessToken`）をログに出力しないでください。
- `redirectUri` はアプリ固有のカスタムスキームを使用し、`https://` スキームを使う場合は App Links（Android）または Universal Links（iOS）の設定が必要です。
