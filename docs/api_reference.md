# APIリファレンス

will_id_sdk の全公開クラス・メソッドの詳細仕様です。

---

## WillIdConfig

SDK全体の設定を保持するイミュータブルなデータクラスです。`willIdConfigProvider` を override する際に渡します。

### コンストラクタ

```dart
const WillIdConfig({
  required String clientId,
  required String redirectUri,
  String authBaseUrl = 'https://devwill.net',
  String apiBaseUrl  = 'https://api.devwill.net',
  List<String> scopes = const ['openid', 'profile', 'email'],
  String authorizePath = '/oauth/authorize',
})
```

### ファクトリ: `fromEnvironment()`

```dart
factory WillIdConfig.fromEnvironment({
  String authBaseUrl = 'https://devwill.net',
  String apiBaseUrl = 'https://api.devwill.net',
  List<String> scopes = const ['openid', 'profile', 'email'],
  String authorizePath = '/oauth/authorize',
})
```

`--dart-define` で渡された環境変数から設定を読み込みます。

| 環境変数 | 必須 | 説明 |
|---|---|---|
| `willIdClientId` | ✓ | OAuth2クライアントID |
| `willIdRedirectUri` | ✓ | リダイレクトURI |
| `willIdIssuer` | — | 認証サーバーURL（省略時は `authBaseUrl` を使用） |

```bash
flutter run \
  --dart-define=willIdClientId=your-client-id \
  --dart-define=willIdRedirectUri=yourapp://callback \
  --dart-define=willIdIssuer=https://staging.devwill.net
```

### プロパティ

| プロパティ | 型 | 必須 | 説明 |
|---|---|---|---|
| `clientId` | `String` | ✓ | Will IDから発行されたOAuth2クライアントID |
| `redirectUri` | `String` | ✓ | 認証後のリダイレクト先URI（カスタムURLスキーム） |
| `authBaseUrl` | `String` | — | 認証サーバーのベースURL |
| `apiBaseUrl` | `String` | — | APIサーバーのベースURL |
| `scopes` | `List<String>` | — | 要求するOAuth2スコープ |
| `authorizePath` | `String` | — | 認可エンドポイントのパス |
| `authorizeUrl` | `String` | — | 認可エンドポイントの完全URL（算出プロパティ） |

---

## WillIdAuthClient

OAuth2認証フローを管理するメインクラスです。直接フロー・カスタムフローの両方に対応します。

### コンストラクタ

```dart
WillIdAuthClient({
  required WillIdConfig config,
  TokenStorage? storage,    // テスト用にモック注入可能
  http.Client? httpClient,  // テスト用にモック注入可能
})
```

### メソッド

#### `buildAuthorizeRequest()`

```dart
AuthorizeRequest buildAuthorizeRequest({String? prompt})
```

OAuth2認可リクエストを構築します。WebViewフロー・外部ブラウザフローの両方で使用可能です。

**引数:**

| 引数 | 型 | 説明 |
|---|---|---|
| `prompt` | `String?` | 認可画面の表示制御（`"login"`, `"consent"` 等） |

**戻り値:** `AuthorizeRequest`（url, codeVerifier, state を含む）

**使用例:**

```dart
final request = authClient.buildAuthorizeRequest();
// WebViewで request.url を開く
// prompt指定: authClient.buildAuthorizeRequest(prompt: 'login')
```

---

#### `exchangeAuthCode()`

```dart
Future<AuthToken> exchangeAuthCode(AuthCodeResult result)
```

認可コードをWill IDサーバーと直接交換してトークンを取得します。取得したトークンはセキュアストレージに自動保存されます。

**引数:**

| 引数 | 型 | 説明 |
|---|---|---|
| `result` | `AuthCodeResult` | 認可コードとcode_verifier |

**戻り値:** `AuthToken`

**例外:**

| 例外 | 発生条件 |
|---|---|
| `TokenExchangeException` | トークン交換リクエストが失敗した |

---

#### `login()`

```dart
Future<AuthToken> login()
```

外部ブラウザで認証フローを開始します。`handleRedirect` でコールバックを受け取るまで完了しません。

**戻り値:** 認証成功時の `AuthToken`

**例外:**

| 例外 | 発生条件 |
|---|---|
| `AuthCancelledException` | ユーザーがブラウザを閉じてキャンセルした |
| `AuthServerException` | 認証サーバーがエラーを返した |
| `TokenExchangeException` | 認可コードとトークンの交換に失敗した |
| `LaunchUrlException` | 外部ブラウザを開けなかった |

---

#### `handleRedirect(Uri uri)`

```dart
Future<void> handleRedirect(Uri uri)
```

外部ブラウザフロー用。カスタムURLスキームで受け取ったリダイレクトURIを処理します。

---

#### `getValidToken()`

```dart
Future<String> getValidToken()
```

有効なアクセストークン文字列を返します。トークンが期限切れ（5分バッファあり）の場合、自動的にリフレッシュを試みます。

**例外:**

| 例外 | 発生条件 |
|---|---|
| `NoSessionException` | 保存済みトークンがない（未ログイン） |
| `TokenRefreshException` | リフレッシュトークンが無効または期限切れ |

---

#### `restoreSession()`

```dart
Future<AuthToken?> restoreSession()
```

アプリ起動時に保存済みセッションを復元します。セッションが存在しない場合は `null` を返します。

---

#### `logout()`

```dart
Future<void> logout()
```

保存済みのトークンをすべて削除します。

---

#### `cancelLogin()`

```dart
void cancelLogin()
```

進行中のログインフローをキャンセルします。`login()` のFutureが `AuthCancelledException` で完了します。

---

#### `hasSession`

```dart
Future<bool> get hasSession
```

セッションが存在するかどうかを返します。

---

#### `config`

```dart
WillIdConfig get config
```

現在の設定を返します。

---

## BackendAuthClient

バックエンド仲介型の認証クライアントです。認可コードを自社バックエンドに送信し、バックエンドが発行するアプリ固有トークン（Sanctum等）を管理します。

### コンストラクタ

```dart
BackendAuthClient({
  required WillIdConfig config,
  required String backendBaseUrl,
  String callbackPath = '/api/auth/willid/callback',
  AppSessionStorage? storage,
  http.Client? httpClient,
  Map<String, String>? defaultHeaders,
})
```

| 引数 | 型 | 必須 | 説明 |
|---|---|---|---|
| `config` | `WillIdConfig` | ✓ | SDK設定 |
| `backendBaseUrl` | `String` | ✓ | バックエンドのベースURL |
| `callbackPath` | `String` | — | コールバックエンドポイントのパス |
| `storage` | `AppSessionStorage?` | — | テスト用モック注入 |
| `httpClient` | `http.Client?` | — | テスト用モック注入 |
| `defaultHeaders` | `Map<String, String>?` | — | 全リクエストに付与するヘッダー |

### メソッド

#### `loginWithCode()`

```dart
Future<AppSession> loginWithCode(
  AuthCodeResult result, {
  Map<String, dynamic>? extraBody,
  Map<String, String>? extraHeaders,
})
```

認可コードをバックエンドに送信してログインします。

**リクエストボディ（自動送信）:**

```json
{
  "code": "...",
  "code_verifier": "...",
  "redirect_uri": "...",
  "client_id": "...",
  "issuer": "..."
}
```

`extraBody` で追加フィールドを送信可能（デバイスID等）。

**戻り値:** `AppSession`

**例外:**

| 例外 | 発生条件 |
|---|---|
| `TokenExchangeException` | バックエンドが非200/201を返した |

---

#### `restoreSession()`

```dart
Future<AppSession?> restoreSession()
```

保存されたセッションを復元します。

---

#### `getValidToken()`

```dart
Future<String> getValidToken()
```

保存されたセッションのトークンを返します。

**例外:** セッションがない場合は `NoSessionException`

---

#### `logout()`

```dart
Future<void> logout()
```

保存されたセッションを削除します。

---

#### `hasSession`

```dart
Future<bool> get hasSession
```

---

## AuthorizeRequest

`buildAuthorizeRequest()` が返す認可リクエストの構成情報です。

### プロパティ

| プロパティ | 型 | 説明 |
|---|---|---|
| `url` | `Uri` | 認可エンドポイントのURL（クエリパラメータ含む） |
| `codeVerifier` | `String` | PKCE code_verifier（トークン交換時に必要） |
| `state` | `String` | CSRFトークン（リダイレクト検証時に必要） |

---

## AuthCodeResult

認可フローから取得した認可コードとcode_verifierを保持するデータクラスです。

### コンストラクタ

```dart
const AuthCodeResult({
  required String code,
  required String codeVerifier,
})
```

### プロパティ

| プロパティ | 型 | 説明 |
|---|---|---|
| `code` | `String` | 認可サーバーから返された認可コード |
| `codeVerifier` | `String` | 認可リクエスト時に生成したcode_verifier |

---

## AppSession

バックエンドが返すセッション情報（アプリ固有トークン + ユーザー情報）を保持するデータクラスです。

### コンストラクタ

```dart
const AppSession({
  required String token,
  String tokenType = 'Bearer',
  Map<String, dynamic>? user,
  Map<String, dynamic>? raw,
})
```

### プロパティ

| プロパティ | 型 | 説明 |
|---|---|---|
| `token` | `String` | バックエンドが発行したトークン |
| `tokenType` | `String` | トークン種別（デフォルト: `"Bearer"`） |
| `user` | `Map<String, dynamic>?` | バックエンドが返したユーザー情報 |
| `raw` | `Map<String, dynamic>?` | バックエンドレスポンスの生データ |
| `authorizationHeader` | `String` | `Authorization` ヘッダー値（`"Bearer xxx"`） |

### ファクトリ

```dart
factory AppSession.fromJson(Map<String, dynamic> json)
```

期待するJSON形式:

```json
{
  "token": "1|abc123...",
  "token_type": "Bearer",
  "user": { "id": 1, "name": "User", ... }
}
```

---

## WillIdApiClient

認証済みAPIリクエストを行うクライアントです。Will ID直接フローで使用します。

### メソッド

#### `getMe()`

```dart
Future<WillIdUser> getMe()
```

ログイン中ユーザーの情報を `/oauth2/userinfo` から取得します。

---

#### `getSupporterStatus()`

```dart
Future<SupporterStatus> getSupporterStatus()
```

ログイン中ユーザーのサポーターステータスを `/v1/me/supporter` から取得します。

---

## WillIdUser

Will IDユーザーの情報を表すイミュータブルなデータクラスです。

### プロパティ

| プロパティ | 型 | 説明 |
|---|---|---|
| `sub` | `String` | Will IDのユーザーID（サブジェクト識別子） |
| `email` | `String?` | メールアドレス |
| `emailVerified` | `bool` | メールアドレス確認済みフラグ |
| `name` | `String?` | 表示名 |
| `nickname` | `String?` | ニックネーム |
| `picture` | `String?` | プロフィール画像のURL |
| `updatedAt` | `int?` | プロフィール最終更新日時 |

---

## AuthToken

OAuth2アクセストークンとメタデータを表すイミュータブルなデータクラスです。

### プロパティ

| プロパティ | 型 | 説明 |
|---|---|---|
| `accessToken` | `String` | APIアクセスに使用するトークン |
| `refreshToken` | `String?` | トークンリフレッシュに使用するトークン |
| `idToken` | `String?` | OpenID Connect IDトークン |
| `tokenType` | `String` | トークン種別 |
| `expiresIn` | `int?` | アクセストークンの有効期限（秒） |
| `issuedAt` | `DateTime?` | トークン取得日時 |
| `isExpired` | `bool` | 期限切れかどうか（5分バッファ付き） |

---

## SupporterStatus

ユーザーのサポーター会員ステータスを表すイミュータブルなデータクラスです。

### プロパティ

| プロパティ | 型 | 説明 |
|---|---|---|
| `isSupporter` | `bool` | サポーター会員かどうか |
| `planName` | `String?` | サポータープラン名 |
| `startedAt` | `DateTime?` | サポーター開始日 |
| `expiresAt` | `DateTime?` | サポーター終了日 |

---

## AuthException

SDK内で発生するすべての認証例外の基底クラスです。`sealed class` なので網羅的にハンドリングできます。

### サブクラス一覧

| クラス | 原因 |
|---|---|
| `AuthCancelledException` | ユーザーが認証フローをキャンセルした |
| `AuthServerException` | 認証サーバーがエラーレスポンスを返した |
| `TokenExchangeException` | 認可コードとトークンの交換に失敗した |
| `TokenRefreshException` | リフレッシュトークンによる更新に失敗した |
| `NoSessionException` | セッションが存在しない（未ログイン） |
| `StorageException` | セキュアストレージの操作に失敗した |
| `PkceException` | PKCE検証に失敗した（stateパラメータ不一致） |
| `LaunchUrlException` | 認証URLを外部ブラウザで開けなかった |
| `ApiException` | APIリクエストが失敗した |

### ハンドリング例

```dart
try {
  await authClient.login();
} on AuthCancelledException {
  // ユーザー操作によるキャンセル
} on AuthServerException catch (e) {
  logger.error('サーバーエラー: ${e.error} - ${e.errorDescription}');
} on AuthException catch (e) {
  showError(e.message);
}
```

---

## Riverpod Provider 一覧

### `willIdConfigProvider`

```dart
final willIdConfigProvider = Provider<WillIdConfig>(...);
```

SDK設定。`ProviderScope` の `overrides` で必ず設定してください。

---

### `willIdAuthClientProvider`

```dart
final willIdAuthClientProvider = Provider<WillIdAuthClient>(...);
```

`WillIdAuthClient` のシングルトンインスタンス。

---

### `willIdApiClientProvider`

```dart
final willIdApiClientProvider = Provider<WillIdApiClient>(...);
```

`WillIdApiClient` のシングルトンインスタンス。

---

### `backendAuthClientProvider`

```dart
final backendAuthClientProvider = Provider<BackendAuthClient?>(...);
```

`BackendAuthClient` のProvider。デフォルトは `null`。バックエンド仲介型フローを使用する場合は override してください。

---

### `authStateProvider`

```dart
final authStateProvider = FutureProvider<AuthToken?>(...);
```

直接フロー用。アプリ起動時にセッションを復元し結果を提供します。ログイン・ログアウト後は `ref.invalidate(authStateProvider)` で再評価します。

---

### `isLoggedInProvider`

```dart
final isLoggedInProvider = Provider<bool>(...);
```

直接フロー用。`authStateProvider` から導出したログイン状態。

---

### `appSessionProvider`

```dart
final appSessionProvider = FutureProvider<AppSession?>(...);
```

バックエンド仲介型フロー用。アプリ起動時にセッションを復元します。

---

### `isAppLoggedInProvider`

```dart
final isAppLoggedInProvider = Provider<bool>(...);
```

バックエンド仲介型フロー用のログイン状態。

---

### `currentUserProvider`

```dart
final currentUserProvider = FutureProvider<WillIdUser?>(...);
```

ログイン済みの場合にWill IDユーザー情報をfetchします。

---

### `supporterStatusProvider`

```dart
final supporterStatusProvider = FutureProvider<SupporterStatus?>(...);
```

ログイン済みの場合にサポーターステータスをfetchします。
