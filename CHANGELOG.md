# CHANGELOG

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
