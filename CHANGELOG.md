# CHANGELOG

## 1.1.0 — 2026-12-10

### flutter_secure_storage 10 系に対応

- `flutter_secure_storage` の制約を `^9.0.0` から `">=9.0.0 <11.0.0"` に広げました。利用側のアプリで 9 系と 10 系のどちらでも選べます。11 系にはまだ対応していません。
- 保存オプション（`AndroidOptions(encryptedSharedPreferences: true)`、`IOSOptions(accessibility: KeychainAccessibility.first_unlock)`）とキー名は変えていません。9 系のままのアプリは、これまでと同じように動きます。

#### 10 系に上げるアプリへの注意

- **Android の保存値は、10 系で最初に起動して読み込んだときに新しい暗号方式へ移されます。** 10 系の既定 `migrateOnAlgorithmChange: true` により、EncryptedSharedPreferences に保存されていた値が自動で移し替えられます。
- **11 系は、この移し替えを済ませたあとでないと使えません。** 10 系の時点で `encryptedSharedPreferences` は「11 系で削除する」と予告されています。9 系から 10 系を飛ばして 11 系に上げると、既存のログイン情報が読めなくなるおそれがあります。10 系で一度リリースし、利用者の端末で移し替えが済んでから 11 系に上げてください。
- **10 系では Android の `resetOnError` の既定が `true` です。** 保存値を復号できないときは値が消え、利用者は再ログインが必要になります。

### Flutter 3.50 に対応

- Flutter 3.50.2 と 3.44.0 で動作を確認しました。
- `freezed_annotation` の制約を `^2.4.0` から `^3.1.0` に上げました。利用側のアプリで `freezed_annotation` を 3 系に上書きしていた dependency_overrides は不要になります（残しても動きます）。2 系を使っているアプリでは解決できなくなります。
- `WillIdConfig`、`WillIdAuthState` を freezed 4 で生成し直しました。公開メンバーは減っていません。
- Flutter 3.47 で非推奨になった `package:flutter/material.dart` は、利用側アプリが `material_ui` に移るまで使い続けます。

### 修正

- `WillIdConfig` の既定パスのテストを実装（`/oauth/authorize`、`/oauth/token`）に合わせました。
- example を flutter_riverpod 3 系で動くように直しました。

## 0.3.0 — 2026-04-07

### 破壊的変更

このバージョンでは認証フローとAPIが大幅に変更されています。v0.2.0 からの移行は [移行ガイド](#移行ガイド-v020--v030) を参照してください。

#### 削除されたクラス

- `WillIdAuthClient` — 削除。WebView認証は `WillIdWebView` ウィジェットに移行
- `WillIdApiClient` — 削除。ユーザー情報はバックエンド経由で取得する設計に変更
- `AuthCodeResult` — `WillIdAuthResult` にリネーム（`redirectUri` フィールド削除）
- `AuthorizeRequest` — 削除（`WillIdWebView` 内部に統合）
- `PkceHelper` — 削除（`WillIdWebView` 内部に統合）
- `TokenStorage` — 削除

#### 変更されたクラス・メソッド

- `BackendAuthClient.loginWithCode()` → `loginWithWillIdResult()` にリネーム
- `WillIdConfig.authorizePath` → `authorizeEndpointPath` にリネーム
- `WillIdConfig.apiBaseUrl` — 削除
- `WillIdConfig` に `tokenEndpointPath` / WebView設定フィールドを追加

#### 変更されたProvider

| 変更前 | 変更後 |
|--------|--------|
| `authStateProvider` | `willIdAuthProvider`（AsyncNotifier）に統合 |
| `isLoggedInProvider` | `isAuthenticatedProvider` |
| `currentUserProvider` | `currentSessionProvider` |
| `appSessionProvider` | `willIdAuthProvider` に統合 |
| `isAppLoggedInProvider` | `isAuthenticatedProvider` |
| `willIdAuthClientProvider` | 削除 |
| `willIdApiClientProvider` | 削除 |
| `supporterStatusProvider` | 削除 |

#### セッション保存形式の変更

セッションの保存キーが変わりました。アプリ更新後の初回起動時に自動的に旧形式から新形式へ移行されます。

| 変更前 | 変更後 |
|--------|--------|
| `will_id_app_session`（JSON一括） | `auth_token` / `auth_token_type` / `auth_user`（3キー） |

#### 依存パッケージの変更

| 削除 | 追加 |
|------|------|
| `url_launcher: ^6.2.0` | `flutter_inappwebview: ^6.0.0` |
| `http: ^1.1.0` | `dio: ^5.4.0` |

プラットフォーム要件が変わります:
- iOS: 12.0 → **11.0** 以上（flutter_inappwebview v6 要件）
- Android: API 23 → **API 19** 以上（flutter_inappwebview v6 要件）

### 追加

#### WillIdWebView ウィジェット

- `WillIdWebView` — `flutter_inappwebview` ベースのアプリ内WebViewウィジェット
  - PKCE パラメータをウィジェット内部で自動生成（code_verifier 64文字 RFC 7636 / SHA256 code_challenge）
  - タイムアウト設定（デフォルト: 5分）
  - ネットワークエラー時のリトライUI
  - iOS 大文字小文字正規化（URLスキームの比較を `toLowerCase()` で実施）
  - `prompt` パラメータ対応
  - `WillIdConfig` の WebView設定フィールドに対応

#### AsyncNotifier ベースの状態管理

- `WillIdAuthNotifier` — `AsyncNotifier<WillIdAuthState>` ベースの認証状態管理
  - `loginWithWillIdResult(WillIdAuthResult)` — WebView認証結果でログイン
  - `logout()` — セッション削除（バックエンドエラーは無視して必ず unauthenticated に）
  - `linkWillId(WillIdAuthResult)` — Will ID 連携
  - `unlinkWillId()` — Will ID 連携解除
  - `refreshWillIdStatus()` — 連携状態の更新（エラー時はサイレント失敗）

#### 新しい例外クラス

- `TokenExchangeException` — named パラメータに変更（`statusCode`, `responseBody`, `message`）
- `MissingIdTokenException` — トークンエンドポイントレスポンスに `id_token` がない場合
- `BackendAuthException` — バックエンドAPIエラー
- `AlreadyLinkedException` — すでに Will ID 連携済み（HTTP 409）
- `UnlinkPermissionException` — 連携解除が拒否された（HTTP 403）
- `AuthorizationTimeoutException` — WebView認証タイムアウト
- `NetworkException` — ネットワーク接続エラー

#### AppSession

- `willIdLinked` フィールドを追加（`user['will_id_linked']` から読み込み）
- `copyWith()` メソッドを追加

#### WillIdConfig

- `authorizeEndpointPath` フィールド（デフォルト: `/oauth2/authorize`）
- `tokenEndpointPath` フィールド（デフォルト: `/oauth2/token`）
- `tokenUrl` getter（`'$authBaseUrl$tokenEndpointPath'`）
- WebView設定フィールド: `webViewUserAgent` / `webViewJavaScriptEnabled` / `webViewCookieEnabled` / `webViewCustomSettings`

### 移行ガイド v0.2.0 → v0.3.0

#### main.dart

```dart
// Before
ProviderScope(
  overrides: [
    willIdConfigProvider.overrideWithValue(config),
    backendAuthClientProvider.overrideWithValue(backendClient),
  ],
)

// After（変更なし。ただし BackendAuthClient のコンストラクタ引数を確認）
ProviderScope(
  overrides: [
    willIdConfigProvider.overrideWithValue(config),
    backendAuthClientProvider.overrideWithValue(
      BackendAuthClient(
        config: config,
        backendBaseUrl: 'https://api.myapp.com',
        callbackPath: '/auth/willid/callback',
        // dio パラメータで Dio インスタンスを注入可能（省略時は自動生成）
      ),
    ),
  ],
)
```

#### AuthGate

```dart
// Before
ref.watch(authStateProvider).when(
  data: (token) => token == null ? LoginScreen() : HomeScreen(),
  ...
)

// After
ref.watch(willIdAuthProvider).when(
  data: (state) => state.status == WillIdAuthStatus.authenticated
      ? HomeScreen()
      : LoginScreen(),
  ...
)
```

#### ログイン

```dart
// Before（url_launcher で外部ブラウザを開く）
await ref.read(willIdAuthClientProvider).login();

// After（WillIdWebView でアプリ内認証）
final result = await Navigator.push<WillIdAuthResult>(
  context,
  MaterialPageRoute(
    builder: (_) => WillIdWebView(
      config: config,
      onResult: (r) => Navigator.pop(context, r),
      onError: (_) => Navigator.pop(context),
      onCancel: () => Navigator.pop(context),
    ),
  ),
);
if (result != null) {
  await ref.read(willIdAuthProvider.notifier).loginWithWillIdResult(result);
}
```

#### ログアウト

```dart
// Before
await ref.read(willIdAuthClientProvider).logout();
ref.invalidate(authStateProvider);

// After
await ref.read(willIdAuthProvider.notifier).logout();
// ref.invalidate 不要（notifier が state を自動更新）
```

---

## 0.2.0 — 2026-04-06

### 追加

#### バックエンド仲介型認証フロー

- `BackendAuthClient` — 自社バックエンドを経由してアプリ固有トークン（Sanctum等）を取得する認証クライアント
  - `loginWithCode(AuthCodeResult)` — 認可コードをバックエンドに送信してログイン
  - `restoreSession()` — 保存済みセッションを復元
  - `getValidToken()` — 保存済みトークンを取得
  - `logout()` — セッションを削除
- `AppSession` — バックエンドが返すトークン+ユーザー情報を保持するデータクラス
- `AppSessionStorage`（非公開）— AppSessionのセキュアストレージ

#### 認可リクエスト構築の公開API化

- `WillIdAuthClient.buildAuthorizeRequest()` — 認可URLを構築して返す公開メソッド
  - WebViewフロー・外部ブラウザフローの両方で使用可能
  - `prompt` パラメータで認可画面の表示制御に対応
- `WillIdAuthClient.exchangeAuthCode(AuthCodeResult)` — 認可コードをWill IDサーバーと直接交換
- `AuthorizeRequest` — 認可URL・codeVerifier・stateを保持するデータクラス
- `AuthCodeResult` — 認可コードとcodeVerifierを保持するデータクラス

#### 設定の拡張

- `WillIdConfig.fromEnvironment()` — `--dart-define` 環境変数からの設定読み込み
- `WillIdConfig.authorizePath` — 認可エンドポイントのパスを設定可能に
- `WillIdConfig.authorizeUrl` — 認可エンドポイントの完全URL算出プロパティ

#### Riverpod Provider

- `backendAuthClientProvider` — BackendAuthClientのProvider（override前提、デフォルトnull）
- `appSessionProvider` — バックエンド仲介型フロー用のセッション状態Provider
- `isAppLoggedInProvider` — バックエンド仲介型フロー用のログイン状態Provider

### 変更

#### セキュリティ改善

- `PkceHelper.generateState()` — stateパラメータの生成を `Random.secure()` ベースに変更（旧実装は `DateTime.microsecondsSinceEpoch` ベースで暗号学的に不十分だった）

#### その他

- `WillIdAuthClient.config` — 現在の設定を取得するgetter追加
- `json_annotation` のバージョン制約を `^4.9.0` に更新

---

## 0.1.0 — 2026-04-03

初期リリースです。

### 追加

#### 認証

- `WillIdAuthClient` — OAuth2 Authorization Code Flow + PKCE による認証クライアント
  - `login()` — 外部ブラウザを開いて認証フローを開始
  - `handleRedirect(Uri)` — カスタムURLスキームのリダイレクトを処理してトークンを取得
  - `getValidToken()` — 有効なアクセストークンを返す（期限切れ時は自動リフレッシュ）
  - `restoreSession()` — アプリ起動時に保存済みセッションを復元
  - `logout()` — 保存済みトークンをすべて削除
  - `cancelLogin()` — 進行中のログインフローをキャンセル
  - `hasSession` — セッション存在確認

#### データモデル（freezed）

- `WillIdConfig` — SDK設定（clientId / redirectUri / authBaseUrl / apiBaseUrl / scopes）
- `AuthToken` — アクセストークンとメタデータ。`isExpired` 算出プロパティ付き（5分バッファ）
- `WillIdUser` — Will IDユーザー情報（sub / email / name / nickname / picture / updatedAt）
- `SupporterStatus` — サポーター会員ステータス（isSupporter / planName / startedAt / expiresAt）

#### APIクライアント

- `WillIdApiClient` — 認証済みAPIリクエストクライアント
  - `getMe()` — `/oauth2/userinfo` からユーザー情報を取得
  - `getSupporterStatus()` — `/v1/me/supporter` からサポーターステータスを取得

#### 例外

- `AuthException`（sealed class）— 全認証例外の基底クラス
- `AuthCancelledException` / `AuthServerException` / `TokenExchangeException` / `TokenRefreshException` / `NoSessionException` / `StorageException` / `PkceException` / `LaunchUrlException` / `ApiException`

#### Riverpod Provider

- `willIdConfigProvider` / `willIdAuthClientProvider` / `willIdApiClientProvider`
- `authStateProvider` / `isLoggedInProvider` / `currentUserProvider` / `supporterStatusProvider`

#### セキュリティ

- `TokenStorage`（非公開）— `flutter_secure_storage` によるトークン永続化
- `PkceHelper`（非公開）— RFC 7636準拠の PKCE ユーティリティ

#### exampleアプリ

- ログイン画面 / ホーム画面 / AuthGate

#### ドキュメント

- `README.md` / `docs/api_reference.md` / `docs/integration_guide.md` / `docs/auth_flow.md` / `docs/troubleshooting.md`

### 依存パッケージ

| パッケージ | バージョン | 用途 |
|---|---|---|
| `flutter_secure_storage` | ^9.0.0 | トークン永続化 |
| `http` | ^1.1.0 | HTTPクライアント |
| `flutter_riverpod` | ^2.4.0 | 状態管理 |
| `freezed_annotation` | ^2.4.0 | イミュータブルデータクラス |
| `json_annotation` | ^4.9.0 | JSONシリアライズ |
| `url_launcher` | ^6.2.0 | 外部ブラウザ起動 |
| `crypto` | ^3.0.0 | SHA-256（PKCE用） |
