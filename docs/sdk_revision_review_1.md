# SDK修正方針ドキュメント レビュー結果

> レビュー日: 2026-04-07
> 対象: `docs/sdk_revision_plan.md`
> レビュアー: Claude (自動レビュー)

---

## 重大（Critical）

### C-1. フロントエンドでの id_token 取得はセキュリティリスク

**該当箇所:** セクション 3-3 `backend_auth_client.dart` — `_fetchIdToken()` の実装

現在の計画では、フロントエンド（Flutter アプリ）が Will ID サーバーの `/oauth/token` エンドポイントに直接 POST して `id_token` を取得する。OAuth 2.0 の `authorization_code` フローにおいて、トークンエンドポイントへのリクエストは本来 **Confidential Client（バックエンド）** が行うべき処理である。

Public Client（モバイルアプリ）がトークンエンドポイントにアクセスする場合、`client_secret` が不要な構成であることが前提だが、ドキュメントにその前提条件が明記されていない。Will ID サーバーが Public Client としての `authorization_code` グラントを許可していること（`client_secret` なしでのトークン交換が可能であること）を明記すべき。

また、取得した `id_token` の **署名検証をフロントエンドで行わない** 設計になっている。`id_token` はバックエンドにそのまま転送されるが、フロントエンドで中間者攻撃によりトークンが改竄されるリスクについて考慮がない。バックエンド側で JWT 署名検証を行う前提であることを明記すべき。

**推奨対応:**
- Will ID サーバーが Public Client のトークン交換をサポートしていることを前提条件として明記
- バックエンド側で `id_token` の JWT 署名検証（`iss`, `aud`, `exp`, `nonce` の検証を含む）を必ず行うことを明記
- フロントエンドで `id_token` のペイロードを読み取る必要がある場合は、署名検証ライブラリ（`jose` パッケージ等）の導入を検討

---

### C-2. トークンエンドポイントのパスが既存コードと不整合

**該当箇所:** セクション 3-3 の `_fetchIdToken()` コード例

計画ドキュメントでは以下のパスを使用している:

```
${config.authBaseUrl}/oauth/token
```

しかし既存の `will_id_auth_client.dart` の `_exchangeCodeForToken()` では:

```
${_config.authBaseUrl}/oauth2/token
```

`/oauth/token` と `/oauth2/token` のどちらが正しいか不明。tcg_verse 側は `/oauth/token` を使用しているとのことだが、SDK の既存コードと矛盾する。これはトークン交換が完全に失敗する致命的なバグになりうる。

**推奨対応:**
- Will ID サーバーの実際のエンドポイントパスを確認し、統一する
- `WillIdConfig` に `tokenPath` プロパティを追加して設定可能にすることも検討

---

### C-3. `WillIdAuthResult` に `redirectUri` を持たせる設計の問題

**該当箇所:** セクション 3-2 `WillIdAuthResult`

```dart
class WillIdAuthResult {
  final String code;
  final String codeVerifier;
  final String redirectUri;
}
```

既存の `AuthCodeResult` は `code` と `codeVerifier` のみだが、新しい `WillIdAuthResult` には `redirectUri` が追加されている。しかし `redirectUri` は `WillIdConfig` から取得可能な値であり、認可結果として持つのは責務の重複。

一方、`backend_auth_client.dart` の `_fetchIdToken()` で `result.redirectUri` を使用している。トークンエンドポイントに送る `redirect_uri` は認可リクエスト時と一致している必要があるため、WebView 側で使った値を引き回す意図は理解できる。ただし `WillIdWebView` が内部で `WillIdConfig.redirectUri` を使用するなら、結果にも `config.redirectUri` と同じ値が入るだけであり、冗長。

**推奨対応:**
- `redirectUri` を `WillIdAuthResult` から削除し、`BackendAuthClient` が `WillIdConfig` から直接参照する設計にするか、理由を明記する
- もし将来的に複数の `redirectUri` をサポートするなら、その旨を記載

---

### C-4. `http` → `dio` 移行の影響範囲が過小評価

**該当箇所:** セクション 2-1, 3-1

`http` パッケージから `dio` への移行が計画されているが、影響を受けるのは `backend_auth_client.dart` だけではない。

現在の `backend_auth_client.dart` は `http.Client` をコンストラクタで受け取るテスタブルな設計になっている:

```dart
BackendAuthClient({
  ...
  http.Client? httpClient,
})
```

`Dio` に変更すると:
1. テストで `mocktail` を使って `http.Client` をモックしている部分が全て書き直しになる
2. `Dio` のモックは `dio` パッケージの `HttpClientAdapter` をモックするか、`dio` 用のモックライブラリが必要
3. テスト方針（セクション 7-2）で「Dio の HTTP リクエストは `mocktail` でモック」と書いてあるが、`Dio` のモックは `http.Client` のモックより複雑。`dio` は内部で `HttpClientAdapter` を使うため、`mocktail` だけでは簡単にモックできない。`http_mock_adapter` パッケージの導入を検討すべき

**推奨対応:**
- `Dio` のテスト戦略を具体化（`http_mock_adapter` or `DioAdapter` のモック方法を明記）
- あるいは、`http` パッケージを維持する選択肢も検討（`dio` にしか無い機能を使わないなら移行不要）

---

## 中程度（Medium）

### M-1. StateNotifier は Riverpod 2.x で非推奨、Notifier への移行を検討すべき

**該当箇所:** セクション 3-6 `will_id_auth_notifier.dart`

Riverpod 2.x 以降では `StateNotifier` は legacy API となっており、`Notifier` / `AsyncNotifier` への移行が推奨されている。pubspec.yaml で `flutter_riverpod: ^2.4.0` を使用しているなら、新規コードは `Notifier` ベースで書くのがベストプラクティス。

```dart
// 推奨: Notifier パターン
@riverpod
class WillIdAuth extends _$WillIdAuth {
  @override
  Future<WillIdAuthState> build() async { ... }
}
```

あるいは code generation なしなら `AsyncNotifier` を使う:

```dart
final willIdAuthProvider = AsyncNotifierProvider<WillIdAuthNotifier, WillIdAuthState>(
  WillIdAuthNotifier.new,
);
```

**推奨対応:**
- `StateNotifier` → `Notifier` / `AsyncNotifier` への変更を検討
- tcg_verse が `StateNotifier` を使っている事情は理解できるが、SDK は新規コードなので最新パターンを採用すべき

---

### M-2. `will_id_config.dart` への InAppWebView 設定追加の詳細が未記載

**該当箇所:** セクション 2-1 変更ファイル一覧

> `lib/src/models/will_id_config.dart` | 修正 | InAppWebView 設定項目を追加

とあるが、セクション 3 の詳細説明に `will_id_config.dart` の変更内容が記載されていない。具体的にどの設定項目を追加するのか不明:
- WebView の User-Agent カスタマイズ？
- JavaScript 有効/無効？
- Cookie 管理設定？
- InAppWebView の初期設定（`InAppWebViewSettings`）のデフォルト値？

**推奨対応:**
- セクション 3 に `will_id_config.dart` の変更詳細を追記

---

### M-3. `token_storage.dart` の扱いが不明

**該当箇所:** ファイル一覧全般

`lib/src/auth/token_storage.dart` は変更ファイル一覧にも削除ファイル一覧にも含まれていない。このファイルは `WillIdAuthClient`（直接フロー）の `AuthToken` 保存に使われている。`WillIdAuthClient` を削除するなら `token_storage.dart` も削除対象のはず。

**推奨対応:**
- `token_storage.dart` を削除対象に追加するか、残す理由を明記

---

### M-4. `auth_exception.dart` の拡張が未計画

**該当箇所:** テスト方針等

新しいフローでは以下の新しいエラーケースが発生する:
- Will ID サーバーへのトークンリクエスト失敗（Step 1 失敗）
- `id_token` がレスポンスに含まれない
- バックエンドへの `id_token` 送信失敗（Step 2 失敗）
- Will ID 連携時の 409 Conflict（既に連携済み）
- 連携解除時の権限エラー

これらに対応する `AuthException` サブクラスの追加が計画に含まれていない。

**推奨対応:**
- `auth_exception.dart` の拡張計画を追記（新規例外クラスの定義）

---

### M-5. `WillIdWebView` ウィジェットの Dispose / ライフサイクル管理が未記載

**該当箇所:** セクション 3-2

`InAppWebView` は重いウィジェットであり、ライフサイクル管理が重要:
- WebView のメモリリーク防止（`InAppWebViewController.dispose()`）
- バックグラウンド遷移時の処理（`didChangeAppLifecycleState`）
- タイムアウト処理（認可ページが応答しない場合）
- ネットワークエラー時のフォールバック UI

**推奨対応:**
- ウィジェットの dispose 処理、タイムアウト、エラー UI の方針を追記

---

### M-6. freezed モデルの扱いが不統一

**該当箇所:** セクション 3-4 `app_session.dart`

既存の `AppSession` は手書きの plain class だが、`WillIdConfig` や `AuthToken` は freezed を使っている。`willIdLinked` フィールドを追加するなら、`AppSession` も freezed に移行して `copyWith` を使えるようにするか、手書きを維持するか方針を統一すべき。

また、新規の `WillIdAuthState` も freezed を使うかどうかの判断が記載されていない。

**推奨対応:**
- `AppSession` を freezed に移行するかどうかを明記
- `WillIdAuthState` / `WillIdAuthResult` の freezed 使用可否を明記

---

### M-7. `WillIdAuthNotifier` のエラーリカバリー戦略が未定義

**該当箇所:** セクション 3-6

`WillIdAuthNotifier` の各メソッドでエラーが発生した場合の状態遷移が明確でない:
- `linkWillId()` 失敗時: `authenticated` のまま？`error` だけセット？
- `refreshWillIdStatus()` 失敗時: 古い `willIdLinked` 値を維持？
- ネットワークエラー時のリトライポリシーは？

**推奨対応:**
- 各メソッドの正常系・異常系の状態遷移図またはテーブルを追加

---

### M-8. `flutter_inappwebview` の iOS/Android プラットフォーム設定が未記載

**該当箇所:** Phase 1, Phase 5

`flutter_inappwebview` を使用するには、プラットフォーム側の設定が必要:
- **iOS**: `Info.plist` に `NSAppTransportSecurity` 設定（HTTP を許可する場合）
- **Android**: `AndroidManifest.xml` に `usesCleartextTraffic` やインターネット権限
- **Android**: `minSdkVersion` の要件確認（InAppWebView v6 は API 19+）
- **iOS**: `ios/Podfile` の minimum deployment target

SDK の README やインテグレーションガイドにこれらの設定手順を含めるべき。

**推奨対応:**
- Phase 6 のドキュメント更新にプラットフォーム設定の説明を含める
- SDK の `pubspec.yaml` に `flutter.plugin.platforms` の定義があるか確認

---

## 軽微（Minor）

### L-1. PKCE code_verifier の生成方式が既存と異なる

**該当箇所:** セクション 3-2

計画では `code_verifier` を「secure random 32バイト → Base64URL」で生成すると記載。しかし既存の `pkce_helper.dart` では 64 文字のランダム文字列（RFC 7636 準拠の `[A-Z] / [a-z] / [0-9] / "-" / "." / "_" / "~"` 文字セット）で生成している。

両方とも RFC 7636 に準拠しているが、32 バイトの Base64URL エンコードは約 43 文字となり、RFC 7636 の最低要件（43 文字）ぎりぎり。既存の 64 文字の方がエントロピーが高い。

**推奨対応:**
- 既存の生成ロジックをそのまま移植するか、明確に新方式に変更する理由を記載

---

### L-2. `WillIdAuthResult` の独立モデルファイルのパスが不統一

**該当箇所:** セクション 3-8, Phase 1

セクション 3-8 では:
```dart
export 'src/models/will_id_auth_result.dart';
```

と `models/` 配下に配置。しかしセクション 3-2 では `WillIdAuthResult` を `will_id_webview.dart` 内で定義するようにも読める。どちらに配置するか明確にすべき。

**推奨対応:**
- `lib/src/models/will_id_auth_result.dart` として独立させることを明記

---

### L-3. `WillIdAuthState` の `isLoginMode` の用途が不明確

**該当箇所:** セクション 3-6

```dart
final bool isLoginMode;   // login / register モード切り替え
```

SDK レベルで login/register のモード切り替えを持つのはアプリ固有のロジック（tcg_verse 依存）に見える。汎用 SDK としては認証状態管理に集中し、UI モードの管理はアプリ側に委譲すべき。

**推奨対応:**
- `isLoginMode` を `WillIdAuthState` から削除するか、SDK として必要な理由を明記

---

### L-4. `will_id_config_provider.dart` の扱いが未記載

**該当箇所:** セクション 3-7

プロバイダー整理の説明で `willIdConfigProvider` は「変更なし」とあるが、このプロバイダーは別ファイル（`will_id_config_provider.dart`）に定義されている。`will_id_providers.dart` への統合を検討するか、分離を維持するかの方針が不明。

---

### L-5. `dio` のバージョン指定

**該当箇所:** セクション 3-1

```yaml
dio: ^5.4.0
```

2026 年 4 月時点で `dio` は v5.x 系が安定版。問題はないが、最新バージョンを確認して記載すべき。

---

### L-6. セクション 4 の tcg_verse 参照パスがハードコード

**該当箇所:** セクション 4 全体

tcg_verse のファイルパス（`tcg_verse/lib/views/auth/will_id_login_view.dart` 等）が記載されているが、リポジトリの構成が変わると無効になる。commit hash やバージョンタグで固定することを推奨。

---

### L-7. `supporter_status.dart` / `will_id_user.dart` の freezed ファイルの扱い

**該当箇所:** 削除ファイル一覧

`will_id_api_client.dart` を削除するなら、`supporter_status.dart`（+ `.freezed.dart`, `.g.dart`）と `will_id_user.dart`（+ `.freezed.dart`, `.g.dart`）も使用箇所がなくなる可能性がある。これらのモデルを残すか削除するかの方針が未記載。

---

## 良い点（Positive）

### P-1. Phase 分けが適切

実装手順が Phase 1〜6 に分かれており、依存関係の順序が正しい。基盤整備 → WebView → 状態管理 → 削除 → Example → ドキュメントという流れは、各 Phase で常にビルドが通る状態を維持できる合理的な順序。

### P-2. 破壊的変更が網羅的に記載

セクション 6 の破壊的変更一覧は、API 変更・プロバイダー変更・依存パッケージ変更・セッション保存形式・バックエンド影響の 5 カテゴリに整理されており、移行作業の見積もりに有用。

### P-3. tcg_verse の参照箇所が具体的

セクション 4 で tcg_verse の参照ファイル・メソッド名が具体的に記載されており、実装者が迷わずに参考コードを特定できる。

### P-4. セッション移行ロジックの考慮

`app_session_storage.dart` の保存形式変更に伴う旧形式からの移行ロジックが計画に含まれている点は、既存ユーザーへの配慮として評価できる。

### P-5. テスト方針の「テストしないこと」が明確

セクション 7-4 でスコープ外を明記しているのは、テスト計画として健全。外部依存（Will ID サーバー、Laravel、`flutter_inappwebview` パッケージ）のバグは SDK のテストスコープ外であることが明確。

### P-6. セキュリティの意識

`flutter_secure_storage` を維持する判断（tcg_verse の `SharedPreferences` 平文保存より安全）や、CSRF 対策（state パラメータ）、PKCE の採用など、セキュリティ面での基本的な考慮がなされている。

---

## 総評

ドキュメントの構成は良好で、tcg_verse の実装を SDK に反映するための計画として全体的に十分な情報量がある。ただし、以下の点を修正前に解決すべき:

1. **トークンエンドポイントのパス不整合**（C-2）は実装前に確認必須
2. **セキュリティ前提条件の明記**（C-1）は設計判断として記録すべき
3. **`http` → `dio` 移行の必要性再検討**（C-4）は工数に直結
4. **StateNotifier vs Notifier の選択**（M-1）は新規コードの将来性に影響
5. **`flutter_inappwebview` のプラットフォーム設定**（M-8）はインテグレーションガイドに必須
