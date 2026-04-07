# SDK修正方針ドキュメント

> 作成日: 2026-04-07
> 最終更新: 2026-04-07（レビュー指摘反映 Rev.1）
> 方針: tcg_verseの実運用実装に寄せる（Aパターン）

---

## 目次

1. [背景と目的](#1-背景と目的)
2. [変更ファイル一覧](#2-変更ファイル一覧)
3. [各ファイルの変更内容](#3-各ファイルの変更内容)
4. [tcg_verseの参照箇所](#4-tcg_verseの参照箇所)
5. [実装手順（推奨順序）](#5-実装手順推奨順序)
6. [破壊的変更の一覧](#6-破壊的変更の一覧)
7. [テスト方針](#7-テスト方針)

---

## 1. 背景と目的

現在のSDKは `authorization_code + PKCE` でコードをバックエンドに送信し、バックエンドがトークン交換を行う設計になっている。しかし tcg_verse の実運用では、フロントエンドが直接 `id_token` を取得してバックエンドに送信するフローを採用している。

このドキュメントでは、SDKをtcg_verseの実装パターンに合わせて修正するための計画を示す。

### 変更の核心

| 項目 | 現状 | 修正後 |
|------|------|--------|
| ブラウザ方式 | `url_launcher`（外部ブラウザ） | `flutter_inappwebview`（アプリ内WebView） |
| 認証フロー | code → バックエンドへ送信 | code → フロントで `id_token` 取得 → バックエンドへ送信 |
| 状態管理 | FutureProvider 9個構成 | AsyncNotifier 1個パターン |
| 連携機能 | 未実装 | link / unlink / status を追加 |

### セキュリティ前提条件

> **【C-1 対応】** フロントエンド（Flutter アプリ）が Will ID サーバーの `/oauth2/token` エンドポイントに直接 POST して `id_token` を取得する設計は、以下の前提条件に依存する。

1. **Will ID サーバーが Public Client のトークン交換をサポートしていること**: Will ID サーバーは、`client_secret` なしでの `authorization_code` グラント（PKCE 必須）を許可する構成になっている。SDK が登録する OAuth クライアントは Public Client（`token_endpoint_auth_method: none`）として設定される。
2. **バックエンド側での `id_token` JWT 署名検証が必須**: フロントエンドで取得した `id_token` はそのままバックエンドに転送される。フロントエンドでは署名検証を行わない。バックエンド側で以下の検証を必ず行うこと:
   - `iss`（発行者）が Will ID サーバーのドメインと一致すること
   - `aud`（対象者）が SDK の `client_id` と一致すること
   - `exp`（有効期限）が現在時刻を超過していないこと
   - `nonce`（リプレイ防止）の検証（使用する場合）
3. **中間者攻撃への対策**: HTTPS 通信を前提とし、`id_token` が経路上で改竄されるリスクはTLS により軽減される。万が一改竄された場合でも、バックエンド側の JWT 署名検証により拒否される。
4. **フロントエンドでの `id_token` ペイロード参照**: 現時点ではフロントエンドで `id_token` のデコード・参照は行わない。将来的に必要となった場合は、`jose` パッケージ等の導入を検討する。

---

## 2. 変更ファイル一覧

### 2-1. 修正する既存ファイル

| ファイル | 変更種別 | 変更概要 |
|---------|---------|---------|
| `pubspec.yaml` | 依存関係変更 | `url_launcher` → `flutter_inappwebview`、`http` → `dio` |
| `lib/src/auth/backend_auth_client.dart` | 大幅修正 | idトークンフローに変更、link/unlink/status メソッド追加 |
| `lib/src/auth/app_session_storage.dart` | 軽微修正 | `will_id_linked` フラグの保存に対応 |
| `lib/src/models/app_session.dart` | 修正 | `willIdLinked` フィールド追加、保存形式を tcg_verse に合わせる |
| `lib/src/models/will_id_config.dart` | 修正 | InAppWebView 設定項目を追加（[3-10 参照](#3-10-libsrcmodelswill_id_configdart修正)） |
| `lib/src/providers/will_id_providers.dart` | 大幅修正 | FutureProvider 群 → AsyncNotifier 1個パターンに整理 |
| `lib/src/models/auth_exception.dart` | 修正 | 新フロー向けの例外クラスを追加（[3-11 参照](#3-11-libsrcmodelsauth_exceptiondart修正)） |
| `lib/will_id_sdk.dart` | 修正 | 新規クラスのエクスポート追加、削除クラスの除去 |
| `example/lib/screens/login_screen.dart` | 修正 | InAppWebView を使ったログイン UI に変更 |
| `example/pubspec.yaml` | 修正 | `flutter_inappwebview` 追加 |

### 2-2. 新規作成するファイル

| ファイル | 内容 |
|---------|------|
| `lib/src/auth/will_id_webview.dart` | InAppWebView を使った認可ページ表示ウィジェット |
| `lib/src/auth/will_id_auth_notifier.dart` | AsyncNotifier ベースの認証状態管理 |
| `lib/src/models/will_id_auth_result.dart` | `WillIdAuthResult` モデル（独立ファイル） |

### 2-3. 削除するファイル

| ファイル | 削除理由 |
|---------|---------|
| `lib/src/auth/pkce_helper.dart` | フロントでのトークン交換は引き続き必要だが、PKCEの生成ロジックは `will_id_webview.dart` 内に統合する（独立ファイルとして不要） |
| `lib/src/auth/will_id_auth_client.dart` | 直接フロー（外部ブラウザ）クライアント。InAppWebView フローに一本化するため削除 |
| `lib/src/api/will_id_api_client.dart` | `/userinfo` や `/v1/me/supporter` の取得はバックエンド経由に変更するため削除（必要なら後で復活） |
| `lib/src/auth/token_storage.dart` | `WillIdAuthClient`（直接フロー）専用のトークン保存。`WillIdAuthClient` 削除に伴い不要（セッション保存は `app_session_storage.dart` に一本化） |

> **注意**: `will_id_auth_client.dart` と `will_id_api_client.dart` を削除すると、直接フロー（バックエンド不使用）を利用しているユーザーは使用不可になる。破壊的変更として明示する（[セクション6](#6-破壊的変更の一覧) 参照）。

> **【M-3 対応】** `token_storage.dart` は `WillIdAuthClient` の `AuthToken` 保存専用であり、`WillIdAuthClient` 削除に伴い使用箇所がなくなるため削除対象に追加した。SDK 全体のセッション保存は `app_session_storage.dart`（`flutter_secure_storage` ベース）に統一する。

---

## 3. 各ファイルの変更内容

### 3-1. `pubspec.yaml`

**変更内容:**

```yaml
# 削除
url_launcher: ^6.2.0
http: ^1.1.0

# 追加
flutter_inappwebview: ^6.0.0
dio: ^5.4.0
```

`crypto` は引き続き PKCE の code_challenge 生成に使用するため残す。

> **【C-4 対応】** `http` → `dio` 移行の理由: tcg_verse で `dio` を使用しており実装パターンを統一するため。また `dio` はインターセプター（認証トークン自動付与、リトライ、ログ）機能が標準で組み込まれており、`link`/`unlink`/`status` API を含む複数のエンドポイント呼び出しで一貫した処理が可能。テストへの影響は [セクション 7-2](#7-2-モックの方針) で詳述する。

---

### 3-2. `lib/src/auth/will_id_webview.dart`（新規）

tcg_verse の `will_id_login_view.dart` を参考に、SDK用のウィジェットとして作成する。

**実装内容:**

- `WillIdWebView` ウィジェット: `flutter_inappwebview` の `InAppWebView` をラップ
- コンストラクタ引数:
  - `authorizeUrl`: 認可エンドポイントURL
  - `redirectUri`: リダイレクトURI
  - `onResult(WillIdAuthResult result)`: 認可成功コールバック
  - `onError(String error)`: エラーコールバック
  - `onCancel()`: ユーザーキャンセルコールバック
  - `timeout`: 認可ページのタイムアウト時間（デフォルト: 120秒）
- `shouldOverrideUrlLoading` でリダイレクトURIをインターセプト
- `onLoadStart` でも302リダイレクトをキャッチ（iOS対応）
- `_handled` フラグで重複処理を防止
- state 検証によるCSRF防止
- iOS の URL Scheme 大文字小文字正規化対応

**【M-5 対応】ライフサイクル管理:**

- `dispose()` で `InAppWebViewController.dispose()` を呼び出し、メモリリークを防止する
- `WidgetsBindingObserver` を実装し、`didChangeAppLifecycleState` でバックグラウンド遷移時に WebView を一時停止（`pause()` / `resume()`）する
- タイムアウト処理: `timeout` パラメータで指定した時間内に認可が完了しない場合、`onError('authorization_timeout')` を呼び出して WebView を閉じる
- ネットワークエラー時: `onLoadError` / `onLoadHttpError` コールバックでエラーUIを表示し、リトライボタンを提供する

**PKCEパラメータ生成（内部）:**
```
code_verifier: secure random 64文字（RFC 7636 準拠: [A-Z] / [a-z] / [0-9] / "-" / "." / "_" / "~"）
code_challenge: SHA256(code_verifier) → Base64URL
state: secure random 16バイト → Base64URL
```

> 既存の `pkce_helper.dart` の生成ロジック（64文字ランダム文字列）をそのまま移植する。32バイト Base64URL（約43文字）はRFC 7636の最低要件ぎりぎりのため、エントロピーの高い64文字方式を維持する。

**返却データ `WillIdAuthResult`:**

> **【C-3 対応】** `redirectUri` を `WillIdAuthResult` から削除する。トークンエンドポイントに送る `redirect_uri` は `BackendAuthClient` が `WillIdConfig.redirectUri` から直接取得する。`WillIdWebView` は内部で `WillIdConfig.redirectUri` を使用するため、結果に含める必要がない。

```dart
class WillIdAuthResult {
  final String code;
  final String codeVerifier;
}
```

> `WillIdAuthResult` は `lib/src/models/will_id_auth_result.dart` に独立ファイルとして配置する（[3-8 参照](#3-8-libwill_id_sdkdart修正)）。

---

### 3-3. `lib/src/auth/backend_auth_client.dart`（大幅修正）

現在の役割（code をそのままバックエンドに送る）から、以下の2ステップフローに変更する。

**変更後のフロー:**

```
Step 1: code + codeVerifier を Will ID サーバーに送信 → id_token 取得
Step 2: id_token をアプリバックエンドに送信 → Sanctum トークン取得
```

**変更するメソッド:**

`loginWithCode()` → `loginWithIdToken()` にリネームし、内部処理を変更

```dart
// 変更前
Future<AppSession> loginWithCode(AuthCodeResult result, {...})
// バックエンドに code + codeVerifier を送信

// 変更後
Future<AppSession> loginWithIdToken(WillIdAuthResult result, {...})
// Step1: Will ID サーバーへ POST /oauth2/token → id_token 取得
// Step2: バックエンドへ POST /auth/willid/callback (will_id_token: idToken)
```

**追加するメソッド:**

```dart
// Will ID 連携
Future<void> linkWillId(WillIdAuthResult result)
// Step1: code → id_token 取得（loginWithIdToken と同じ処理）
// Step2: 認証済みトークンを付けて POST /auth/willid/link (will_id_token: idToken)

// Will ID 連携解除
Future<void> unlinkWillId()
// DELETE /auth/willid/link（認証済みトークンを付けて送信）

// Will ID 連携状態確認
Future<WillIdStatus> getWillIdStatus()
// GET /auth/willid/status → { will_id_linked: bool, will_id_linked_at: DateTime? }
```

**Step1 の実装詳細（内部メソッド `_fetchIdToken`）:**

> **【C-2 対応】** トークンエンドポイントのパスを `/oauth2/token` に統一する。既存の `will_id_auth_client.dart` の `_exchangeCodeForToken()` で使用されている `/oauth2/token` が正しいパス。tcg_verse 側が `/oauth/token` を使用しているのは tcg_verse 固有の設定の可能性があるため、SDK としては既存の `/oauth2/token` を採用する。なお、将来的な柔軟性のため、`WillIdConfig` に `tokenEndpointPath` プロパティを追加し、デフォルト値を `/oauth2/token` としつつ変更可能にする（[3-10 参照](#3-10-libsrcmodelswill_id_configdart修正)）。

```dart
// Dio を使って Will ID サーバーにトークンリクエスト
final response = await _dio.post(
  '${config.authBaseUrl}${config.tokenEndpointPath}',  // デフォルト: /oauth2/token
  data: {
    'grant_type': 'authorization_code',
    'code': result.code,
    'client_id': config.clientId,
    'redirect_uri': config.redirectUri,  // WillIdConfig から直接取得
    'code_verifier': result.codeVerifier,
  },
);
return response.data['id_token'] as String;
```

**コンストラクタの変更（Dio 注入）:**

```dart
// 変更前
BackendAuthClient({
  ...
  http.Client? httpClient,
})

// 変更後
BackendAuthClient({
  ...
  Dio? dio,  // テスト時に DioAdapter をセットした Dio インスタンスを注入可能
})
```

**変更しないメソッド:**
- `restoreSession()` - ロジック変更なし（保存形式が変わるので内部は更新）
- `getValidToken()` - 変更なし
- `logout()` - 変更なし
- `hasSession` - 変更なし

---

### 3-4. `lib/src/models/app_session.dart`（修正）

tcg_verse の `AuthSession` / `SharedPreferenceManager` の保存形式に合わせる。

**【M-6 対応】freezed 方針:** `AppSession` は手書き plain class を維持する。理由は以下の通り:
- 既存の `AppSession` が plain class であり、freezed 移行は保存・復元ロジックとの整合性が複雑
- `copyWith` が必要な場面は `willIdLinked` フラグの更新程度であり、手動で実装可能
- 新規クラス `WillIdAuthState` は freezed を使用する（状態遷移パターンで `copyWith` が多用されるため）
- 新規クラス `WillIdAuthResult` は plain class とする（フィールドが少なく freezed のオーバーヘッドに見合わない）

**追加するフィールド:**

```dart
class AppSession {
  final String token;
  final String tokenType;
  final Map<String, dynamic>? user;
  final bool willIdLinked;   // ← 追加
  final Map<String, dynamic>? raw;

  // 手動 copyWith
  AppSession copyWith({bool? willIdLinked}) {
    return AppSession(
      token: token,
      tokenType: tokenType,
      user: user,
      willIdLinked: willIdLinked ?? this.willIdLinked,
      raw: raw,
    );
  }
}
```

**保存形式の変更:**

現在は JSON を単一キーに保存しているが、tcg_verse に合わせてキーを分離する。
ただし `flutter_secure_storage` は維持（tcg_verse の `SharedPreferences` 平文保存よりセキュア）。

```
auth_token      → token 文字列
auth_token_type → tokenType 文字列
auth_user       → user JSON 文字列
```

> 既存の保存形式と異なるため、アプリ初回起動時にセッション復元が失敗する可能性がある。
> `app_session_storage.dart` の `loadSession()` に旧形式からの移行ロジックを追加する。

---

### 3-5. `lib/src/auth/app_session_storage.dart`（軽微修正）

**変更内容:**
- 保存キーを `auth_token` / `auth_token_type` / `auth_user` の3キー構成に変更
- `willIdLinked` を `auth_user` JSON 内の `will_id_linked` フィールドから読み取る
- 旧形式（単一JSON）からの移行ロジックを `loadSession()` に追加

---

### 3-6. `lib/src/auth/will_id_auth_notifier.dart`（新規）

tcg_verse の `AuthViewModel` パターンを参考に作成する。

> **【M-1 対応】** Riverpod 2.x 以降では `StateNotifier` は legacy API のため、新規コードは `AsyncNotifier` ベースで実装する。tcg_verse は `StateNotifier` を使用しているが、SDK は新規コードなので最新パターンを採用する。

**状態クラス（freezed 使用）:**

```dart
@freezed
class WillIdAuthState with _$WillIdAuthState {
  const factory WillIdAuthState({
    @Default(WillIdAuthStatus.initial) WillIdAuthStatus status,
    AppSession? session,
    AuthException? error,
  }) = _WillIdAuthState;
}

enum WillIdAuthStatus { initial, loading, authenticated, unauthenticated }
```

> **【L-3 対応】** `isLoginMode` は SDK レベルではなくアプリ固有のロジック（tcg_verse 依存）のため、`WillIdAuthState` から除外した。login/register のモード切り替えはアプリ側で管理すること。

**AsyncNotifier クラス `WillIdAuthNotifier`:**

```dart
final willIdAuthProvider = AsyncNotifierProvider<WillIdAuthNotifier, WillIdAuthState>(
  WillIdAuthNotifier.new,
);

class WillIdAuthNotifier extends AsyncNotifier<WillIdAuthState> {
  @override
  Future<WillIdAuthState> build() async {
    // セッション復元を試行
    return _initialize();
  }

  // ログイン
  Future<void> loginWithWillIdResult(WillIdAuthResult result);

  // ログアウト
  Future<void> logout();

  // Will ID 連携
  Future<void> linkWillId(WillIdAuthResult result);

  // Will ID 連携解除
  Future<void> unlinkWillId();

  // ステータス確認（will_id_linked フラグ更新）
  Future<void> refreshWillIdStatus();
}
```

**【M-7 対応】エラーリカバリー戦略:**

各メソッドの正常系・異常系の状態遷移を以下に定義する。基本方針として、認証状態に影響しない操作（link/unlink/status）が失敗しても認証状態は維持し、`error` フィールドにエラー情報をセットする。

| メソッド | 正常系の状態遷移 | 異常系の状態遷移 |
|---------|----------------|----------------|
| `build()` | `initial` → `authenticated`（セッション有） / `unauthenticated`（セッション無） | `initial` → `unauthenticated`（復元失敗時。破損データは削除） |
| `loginWithWillIdResult()` | 現状態 → `loading` → `authenticated` | 現状態 → `loading` → `unauthenticated` + `error` セット |
| `logout()` | `authenticated` → `unauthenticated` | `authenticated` → `unauthenticated`（ログアウトは常に成功扱い。バックエンド通知失敗はログのみ） |
| `linkWillId()` | `authenticated` 維持 + `willIdLinked = true` | `authenticated` 維持 + `error` セット（409 Conflict = 既に連携済みの場合は `AlreadyLinkedException`） |
| `unlinkWillId()` | `authenticated` 維持 + `willIdLinked = false` | `authenticated` 維持 + `error` セット |
| `refreshWillIdStatus()` | `authenticated` 維持 + `willIdLinked` 更新 | `authenticated` 維持 + 古い `willIdLinked` 値を維持（サイレント失敗） |

**リトライポリシー:** SDK 自体にはリトライロジックを組み込まない。`Dio` のインターセプターでリトライを実装したい場合は、利用者が `BackendAuthClient` コンストラクタにカスタム `Dio` インスタンスを注入することで対応可能とする。

---

### 3-7. `lib/src/providers/will_id_providers.dart`（大幅修正）

現在の9プロバイダー構成を整理する。

**削除するプロバイダー:**
- `authStateProvider` → AsyncNotifier に統合
- `isLoggedInProvider` → AsyncNotifier の `status` から算出
- `currentUserProvider` → AsyncNotifier の `session.user` から取得
- `supporterStatusProvider` → バックエンド経由に変更（API クライアント削除のため）
- `willIdAuthClientProvider` → `will_id_auth_client.dart` 削除に伴い削除
- `willIdApiClientProvider` → `will_id_api_client.dart` 削除に伴い削除

**残す・変更するプロバイダー:**
- `willIdConfigProvider` → 変更なし（`WillIdConfig` の override 用）
- `backendAuthClientProvider` → `BackendAuthClient` の提供（名称変更の可能性あり）

**追加するプロバイダー:**
- `willIdAuthProvider` → `AsyncNotifierProvider<WillIdAuthNotifier, WillIdAuthState>`
- `isAuthenticatedProvider` → `.select()` で `status == authenticated` を取得するショートカット
- `currentSessionProvider` → `.select()` で `session` を取得するショートカット

---

### 3-8. `lib/will_id_sdk.dart`（修正）

**エクスポートを追加:**
```dart
export 'src/auth/will_id_webview.dart';
export 'src/auth/will_id_auth_notifier.dart';
export 'src/models/will_id_auth_result.dart'; // WillIdAuthResult を独立モデルファイルとして配置
```

**エクスポートを削除:**
```dart
// 削除
export 'src/auth/pkce_helper.dart'; // 既に internal
export 'src/auth/will_id_auth_client.dart'; // ファイル削除
export 'src/api/will_id_api_client.dart'; // ファイル削除
export 'src/auth/token_storage.dart'; // ファイル削除
// AuthCodeResult / AuthorizeRequest も外部公開不要になる
```

---

### 3-9. `example/lib/screens/login_screen.dart`（修正）

外部ブラウザ起動の UI を削除し、`WillIdWebView` を使ったログインフローに変更する。

**変更後の UI:**
- 「Will ID でログイン」ボタンをタップすると `WillIdWebView` ウィジェットに遷移
- 認可完了後に `loginWithWillIdResult()` を呼び出し
- エラー時はエラーメッセージを表示してログイン画面に戻る

---

### 3-10. `lib/src/models/will_id_config.dart`（修正）

> **【M-2 対応】** InAppWebView の設定項目および【C-2 対応】トークンエンドポイントパスの設定を追加する。

**追加するフィールド:**

```dart
class WillIdConfig {
  // --- 既存フィールド ---
  final String clientId;
  final String authBaseUrl;
  final String redirectUri;
  final String backendBaseUrl;

  // --- 追加フィールド ---

  /// トークンエンドポイントのパス（デフォルト: '/oauth2/token'）
  /// Will ID サーバーの構成に応じて変更可能
  final String tokenEndpointPath;

  /// 認可エンドポイントのパス（デフォルト: '/oauth2/authorize'）
  final String authorizeEndpointPath;

  /// InAppWebView の User-Agent カスタマイズ（null でデフォルト）
  final String? webViewUserAgent;

  /// InAppWebView で JavaScript を有効にするか（デフォルト: true）
  final bool webViewJavaScriptEnabled;

  /// InAppWebView で Cookie を有効にするか（デフォルト: true）
  final bool webViewCookieEnabled;

  /// InAppWebView のカスタム設定（上級者向け、InAppWebViewSettings をそのまま渡す）
  final InAppWebViewSettings? webViewCustomSettings;

  const WillIdConfig({
    required this.clientId,
    required this.authBaseUrl,
    required this.redirectUri,
    required this.backendBaseUrl,
    this.tokenEndpointPath = '/oauth2/token',
    this.authorizeEndpointPath = '/oauth2/authorize',
    this.webViewUserAgent,
    this.webViewJavaScriptEnabled = true,
    this.webViewCookieEnabled = true,
    this.webViewCustomSettings,
  });
}
```

---

### 3-11. `lib/src/models/auth_exception.dart`（修正）

> **【M-4 対応】** 新フローで発生する新しいエラーケースに対応する例外クラスを追加する。

**追加する例外クラス:**

```dart
/// トークンエンドポイントへのリクエスト失敗（Step 1）
class TokenExchangeException extends AuthException {
  final int? statusCode;
  final String? responseBody;
  TokenExchangeException({this.statusCode, this.responseBody, String? message})
      : super(message ?? 'Failed to exchange code for id_token');
}

/// id_token がレスポンスに含まれない
class MissingIdTokenException extends AuthException {
  MissingIdTokenException()
      : super('id_token not found in token response');
}

/// バックエンドへの id_token 送信失敗（Step 2）
class BackendAuthException extends AuthException {
  final int? statusCode;
  final String? responseBody;
  BackendAuthException({this.statusCode, this.responseBody, String? message})
      : super(message ?? 'Failed to authenticate with backend');
}

/// Will ID 連携時の 409 Conflict（既に連携済み）
class AlreadyLinkedException extends AuthException {
  AlreadyLinkedException()
      : super('Will ID is already linked to this account');
}

/// Will ID 連携解除時の権限エラー
class UnlinkPermissionException extends AuthException {
  UnlinkPermissionException()
      : super('Insufficient permissions to unlink Will ID');
}

/// WebView の認可タイムアウト
class AuthorizationTimeoutException extends AuthException {
  AuthorizationTimeoutException()
      : super('Authorization timed out');
}

/// ネットワークエラー（Dio の ConnectionError 等をラップ）
class NetworkException extends AuthException {
  final dynamic originalError;
  NetworkException({this.originalError, String? message})
      : super(message ?? 'Network error occurred');
}
```

---

## 4. tcg_verseの参照箇所

> **【L-6 対応】** 以下の参照パスは 2026-04-07 時点の tcg_verse リポジトリ構成に基づく。リポジトリ構成が変更された場合はファイル名やクラス名で検索すること。

### 4-1. InAppWebView の実装

**参照先:** `tcg_verse/lib/views/auth/will_id_login_view.dart`

- `shouldOverrideUrlLoading` でリダイレクトをインターセプトするパターン
- `_handled` フラグによる重複処理防止
- iOS URL Scheme の大文字小文字正規化
- `onLoadStart` でのリダイレクトキャッチ（iOS 302対応）

### 4-2. フロントエンドでの id_token 取得

**参照先:** `tcg_verse/lib/services/api_service.dart` の `loginWithWillId()` メソッド

- Step1: `$issuer/oauth/token` への POST リクエスト（`grant_type: authorization_code`）
- Step2: `id_token` を抽出して `${_authApiUrl}auth/willid/callback` に送信するパターン
- 同ファイルの `linkWillId()` メソッド（連携フロー）

> **注意:** tcg_verse では `/oauth/token` パスを使用しているが、SDK では `/oauth2/token` を採用する（[C-2 対応](#3-3-libsrcauthbackend_auth_clientdart大幅修正) 参照）。tcg_verse のバックエンド設定も確認し、必要に応じてパスを `WillIdConfig.tokenEndpointPath` で設定可能にした。

### 4-3. AsyncNotifier パターン（参考: StateNotifier パターン）

**参照先:** `tcg_verse/lib/view_models/auth_view_model.dart`

- `AuthStatus` enum の設計（initial / loading / authenticated / unauthenticated）
- `AuthState` の構造（status / session / errorMessage / infoMessage）
- `loginWithWillIdResult()` の実装
- `isWillIdAvailable` ゲッターによる機能フラグ管理

> SDK ではこのパターンを `AsyncNotifier` ベースに書き直して実装する（[M-1 対応](#3-6-libsrcauthwill_id_auth_notifierdart新規)）。

### 4-4. トークン保存形式

**参照先:** `tcg_verse/lib/utils/shared_preference_manager.dart` の `saveAuthSession()`

- `_authTokenKey` / `_authTokenTypeKey` / `_authUserKey` の3キー分離保存
- `will_id_linked` フラグの管理方法（`AuthUser.willIdLinked` を JSON 経由で保持）

### 4-5. Link / Unlink / Status の実装

**参照先:**
- `tcg_verse/lib/services/api_service.dart` の `linkWillId()` / `getWillIdStatus()`
- バックエンド側: `app/Http/Controllers/Auth/WillIdLinkController.php`
- バックエンド側: `app/Http/Controllers/Auth/WillIdUnlinkController.php`
- バックエンド側: `app/Http/Controllers/Auth/WillIdStatusController.php`

APIエンドポイントのパス構成（`/auth/willid/link`, `DELETE /auth/willid/link`, `/auth/willid/status`）と、バックエンドが期待するリクエスト形式の把握に使用する。

### 4-6. will_id_linked フラグ

**参照先:** `tcg_verse/lib/models/auth/auth_user.dart`

- `bool? willIdLinked` フィールドの定義
- `fromJson()` での `json['will_id_linked']` マッピング

---

## 5. 実装手順（推奨順序）

### Phase 1: 基盤整備

**目的:** 新しい依存関係とコアモデルを整備する

1. **`pubspec.yaml` 更新**
   - `flutter_inappwebview` と `dio` を追加
   - `url_launcher` と `http` を削除
   - `flutter pub get` を実行

2. **`WillIdAuthResult` モデルを `lib/src/models/will_id_auth_result.dart` に新規作成**
   - `code` と `codeVerifier` の2フィールドのみ（`redirectUri` は含めない）
   - 既存の `AuthCodeResult` は `WillIdAuthResult` に名称変更（下位互換エイリアスを一時的に残しても良い）

3. **`app_session.dart` に `willIdLinked` フィールドを追加**
   - `fromJson()` / `toJson()` の更新
   - 手動 `copyWith` メソッドの追加

4. **`app_session_storage.dart` を3キー形式に変更**
   - 旧形式からの移行ロジックを実装（初回は旧キーを読んで新キーに書き直す）

5. **`auth_exception.dart` に新規例外クラスを追加**
   - `TokenExchangeException`, `MissingIdTokenException`, `BackendAuthException`, `AlreadyLinkedException`, `UnlinkPermissionException`, `AuthorizationTimeoutException`, `NetworkException`

6. **`will_id_config.dart` に設定項目を追加**
   - `tokenEndpointPath`, `authorizeEndpointPath`, WebView 設定項目

---

### Phase 2: WebView フロー実装

**目的:** InAppWebView による認可フローを実装する

7. **`will_id_webview.dart` を新規作成**
   - `WillIdWebView` ウィジェットの実装
   - PKCE パラメータ生成ロジックを内部に統合（`pkce_helper.dart` の64文字生成ロジックを移植）
   - `WillIdAuthResult` を返すコールバック設計
   - ライフサイクル管理（dispose, バックグラウンド対応, タイムアウト, エラーUI）の実装

8. **`backend_auth_client.dart` を修正**
   - コンストラクタの `http.Client?` → `Dio?` に変更
   - 内部メソッド `_fetchIdToken()` を追加（Dio で Will ID サーバーにトークンリクエスト、パスは `config.tokenEndpointPath` を使用）
   - `loginWithCode()` → `loginWithIdToken()` にリネーム・処理変更
   - `linkWillId()` / `unlinkWillId()` / `getWillIdStatus()` を追加
   - 各メソッドで適切な `AuthException` サブクラスをスローするように実装

---

### Phase 3: 状態管理リファクタリング

**目的:** AsyncNotifier パターンに移行する

9. **`will_id_auth_notifier.dart` を新規作成**
   - `WillIdAuthState`（freezed）/ `WillIdAuthStatus` の定義
   - `WillIdAuthNotifier extends AsyncNotifier` の実装
   - 各メソッド（build / loginWithWillIdResult / logout / linkWillId / unlinkWillId / refreshWillIdStatus）の実装
   - エラーリカバリー戦略に基づく状態遷移の実装

10. **`will_id_providers.dart` を更新**
    - 旧プロバイダーを削除
    - `willIdAuthProvider`（AsyncNotifierProvider）を追加
    - ショートカットプロバイダーを追加

---

### Phase 4: 不要コード削除

**目的:** 削除対象ファイルを整理してビルドエラーを修正する

11. **`will_id_auth_client.dart` を削除**
12. **`will_id_api_client.dart` を削除**
13. **`pkce_helper.dart` を削除**（`will_id_webview.dart` に統合済み）
14. **`token_storage.dart` を削除**（`WillIdAuthClient` 削除に伴い不要）
15. **`will_id_sdk.dart` のエクスポートを整理**

---

### Phase 5: Example アプリ更新

**目的:** 新しい API に合わせた Example を動作させる

16. **`example/pubspec.yaml` に `flutter_inappwebview` を追加**
17. **`example/lib/screens/login_screen.dart` を更新**
    - `WillIdWebView` を使ったログイン画面に変更
18. **`example/lib/config/example_providers.dart` を更新**
    - 旧プロバイダーを削除、新 AsyncNotifier Provider に切り替え
19. **全体の動作確認**

---

### Phase 6: ドキュメント・プラットフォーム設定

> **【M-8 対応】** プラットフォーム固有の設定手順をドキュメントに含める。

20. **`README.md` の Quick Start を更新**
21. **`docs/integration_guide.md` を更新**（以下のプラットフォーム設定を含む）

**iOS の設定:**
- `ios/Podfile` の minimum deployment target 確認（InAppWebView v6 は iOS 11.0+）
- `Info.plist` に `NSAppTransportSecurity` 設定（開発環境で HTTP を許可する場合）
- カスタム URL Scheme を使う場合は `CFBundleURLTypes` の設定

**Android の設定:**
- `android/app/build.gradle` の `minSdkVersion` 確認（InAppWebView v6 は API 19+）
- `AndroidManifest.xml` に `<uses-permission android:name="android.permission.INTERNET"/>` の確認
- 開発環境で HTTP を許可する場合は `usesCleartextTraffic="true"` の設定
- ProGuard ルールの追加（リリースビルド時）

22. **`CHANGELOG.md` に破壊的変更を記載**

---

## 6. 破壊的変更の一覧

### 6-1. API 変更

| 変更前 | 変更後 | 影響 |
|-------|-------|------|
| `WillIdAuthClient` クラス | 削除 | 直接フローを使っているアプリはすべて移行が必要 |
| `WillIdApiClient` クラス | 削除 | `/userinfo` や `/v1/me/supporter` を直接取得しているアプリは移行が必要 |
| `BackendAuthClient.loginWithCode()` | `loginWithIdToken()` にリネーム | バックエンドフローを使っているアプリはメソッド名変更が必要 |
| `AuthCodeResult` クラス | `WillIdAuthResult` にリネーム（`redirectUri` フィールド無し） | 参照箇所を全て変更する必要あり |
| `AuthorizeRequest` クラス | `WillIdWebView` 内部に統合、外部公開廃止 | 手動で認可URLを構築していたアプリは対応が必要 |
| `PkceHelper` クラス | 削除（内部統合） | 直接使用しているアプリは対応が必要（internal だったので少ないはず） |
| `TokenStorage` クラス | 削除 | 直接フローのトークン保存を使用していた場合は対応が必要 |

### 6-2. プロバイダー変更

| 変更前 | 変更後 | 影響 |
|-------|-------|------|
| `authStateProvider` | `willIdAuthProvider` に統合 | 参照箇所を変更する必要あり |
| `isLoggedInProvider` | `isAuthenticatedProvider`（select ショートカット） | 参照箇所を変更する必要あり |
| `currentUserProvider` | `currentSessionProvider`（select ショートカット） | 参照箇所を変更する必要あり |
| `supporterStatusProvider` | 削除 | バックエンド経由での取得に変更する必要あり |
| `appSessionProvider` | `willIdAuthProvider` に統合 | 参照箇所を変更する必要あり |
| `isAppLoggedInProvider` | `isAuthenticatedProvider` | 参照箇所を変更する必要あり |
| `willIdAuthClientProvider` | 削除 | 参照箇所を削除する必要あり |
| `willIdApiClientProvider` | 削除 | 参照箇所を削除する必要あり |

### 6-3. 依存パッケージ変更

| 削除 | 追加 |
|-----|-----|
| `url_launcher: ^6.2.0` | `flutter_inappwebview: ^6.0.0` |
| `http: ^1.1.0` | `dio: ^5.4.0` |

### 6-4. セッション保存形式の変更

`AppSession` の保存キーが変わるため、アプリ更新後の初回起動時に旧セッションが読み込めない。
`app_session_storage.dart` の `loadSession()` に移行ロジックを実装する（旧キーが存在する場合は読み込んで新形式で書き直す）。

### 6-5. バックエンドへの影響

バックエンドが受け取るペイロードが変わる。

| 変更前 | 変更後 |
|-------|-------|
| `{ code, code_verifier, redirect_uri, client_id, issuer, ...extra }` | `{ will_id_token: <JWT id_token> }` |

既存のバックエンドがコールバックエンドポイントで `code` を受け取る実装になっている場合、バックエンド側の変更も必要になる。tcg_verse バックエンドはすでに `will_id_token`（id_token）を受け取る設計になっているため、tcg_verse バックエンドとセットで利用するならバックエンド変更は不要。

---

## 7. テスト方針

### 7-1. 単体テスト

**`will_id_webview.dart`:**
- PKCE パラメータ生成の正確性（code_challenge = SHA256(code_verifier) の Base64URL エンコード）
- code_verifier が64文字のRFC 7636準拠文字列であること
- state パラメータによる CSRF 検証ロジック
- リダイレクト URI のインターセプト判定（iOS 大文字小文字正規化を含む）
- `_handled` フラグによる重複処理防止
- タイムアウト処理の動作確認

**`backend_auth_client.dart`:**
- `_fetchIdToken()` のリクエスト形式が正しいか（`grant_type`, `code`, `code_verifier` など）
- `_fetchIdToken()` が `config.tokenEndpointPath` を使用していること
- `_fetchIdToken()` が `config.redirectUri` を使用していること（`WillIdAuthResult` からではなく）
- `loginWithIdToken()` の2ステップフロー（Step1 失敗時に `TokenExchangeException`、Step2 失敗時に `BackendAuthException`）
- `id_token` がレスポンスに含まれない場合に `MissingIdTokenException` がスローされること
- `linkWillId()` が認証済みトークンを含むリクエストを送るか
- `linkWillId()` で 409 レスポンス時に `AlreadyLinkedException` がスローされること
- `unlinkWillId()` が `DELETE` メソッドでリクエストを送るか

**`app_session_storage.dart`:**
- 新形式（3キー）での保存・読み込みが正しいか
- 旧形式からの移行ロジックが正しく動作するか（旧キーが存在 / 存在しない両ケース）

**`will_id_auth_notifier.dart`:**
- `build()` でセッションが正しく復元されるか
- `loginWithWillIdResult()` 成功時に状態が `authenticated` になるか
- `loginWithWillIdResult()` 失敗時に状態が `unauthenticated` になり `error` がセットされるか
- `logout()` 後に状態が `unauthenticated` になるか
- `linkWillId()` 成功時に `authenticated` を維持し `willIdLinked` が `true` になるか
- `linkWillId()` 失敗時に `authenticated` を維持し `error` がセットされるか
- `unlinkWillId()` の状態遷移
- `refreshWillIdStatus()` 失敗時に古い `willIdLinked` 値が維持されるか

**`auth_exception.dart`:**
- 各例外クラスが正しいメッセージを持つか
- `TokenExchangeException` が `statusCode` と `responseBody` を保持するか

### 7-2. モックの方針

> **【C-4 対応】** `http` → `dio` 移行に伴うテストモック戦略を以下に詳述する。

- `BackendAuthClient` はインターフェース（abstract class）として定義し、`WillIdAuthNotifier` のテストではモックを注入する
- **Dio のモック方法:** `http_mock_adapter` パッケージ（`^0.6.1`）を `dev_dependencies` に追加し、`DioAdapter` を使って HTTP レスポンスをモックする

```dart
// テストでの Dio モック例
final dioAdapter = DioAdapter(dio: dio);

dioAdapter.onPost(
  '/oauth2/token',
  (server) => server.reply(200, {
    'id_token': 'mock_jwt_token',
    'access_token': 'mock_access_token',
    'token_type': 'Bearer',
  }),
  data: Matchers.any,
);

// エラーケース
dioAdapter.onPost(
  '/oauth2/token',
  (server) => server.reply(401, {'error': 'invalid_grant'}),
  data: Matchers.any,
);
```

- 既存のテスト（`http.Client` をモックしていた部分）は全て `DioAdapter` ベースに書き直す。主な書き直し対象:
  - `test/auth/backend_auth_client_test.dart` — HTTP リクエスト/レスポンスのモック全体
  - `test/providers/` 配下のテスト — `BackendAuthClient` のモック注入方法
- `flutter_secure_storage` はテスト環境で `FlutterSecureStorage.setMockInitialValues()` を使用

### 7-3. 統合テスト（Example アプリ）

以下のシナリオを手動で確認する（自動化は後のフェーズで検討）:

| シナリオ | 確認ポイント |
|--------|------------|
| 初回ログイン | WebView が開き、認可後に Sanctum トークンが取得できること |
| セッション復元 | アプリ再起動後にログイン状態が維持されること |
| ログアウト | ログアウト後にセッションが削除されること |
| Will ID 連携 | 既存セッションから WebView を開き、連携が完了すること |
| Will ID 連携解除 | 連携解除後に `will_id_linked` が `false` になること |
| ステータス確認 | `getWillIdStatus()` が正しい連携状態を返すこと |
| エラーケース | ネットワークエラー・JWT検証失敗時に適切な `AuthException` サブクラスが返ること |
| タイムアウト | 認可ページ無応答時に `AuthorizationTimeoutException` が返ること |
| 旧セッション移行 | 旧形式で保存されたセッションが新形式に正しく移行されること |

### 7-4. テストしないこと（スコープ外）

- Will ID サーバー（`devwill.net`）自体の動作
- バックエンド（Laravel）側の JWT 検証ロジック
- `flutter_inappwebview` パッケージ自体のバグ
- `dio` / `http_mock_adapter` パッケージ自体のバグ
