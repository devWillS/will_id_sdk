# SDK修正方針ドキュメント 修正サマリー（Rev.1）

> 修正日: 2026-04-07
> 対象: `docs/sdk_revision_plan.md`
> 元レビュー: `docs/sdk_revision_review_1.md`

---

## 修正概要

レビューで指摘された **重大4件・中程度8件** の全12件について修正を実施した。軽微（Minor）7件のうち関連する内容も一部反映した。

---

## 重大（Critical）4件の対応

### C-1. フロントエンドでの id_token 取得のセキュリティ前提条件

**対応内容:** セクション1に「セキュリティ前提条件」サブセクションを新設し、以下を明記した。

- Will ID サーバーが Public Client（`client_secret` 不要）でのトークン交換をサポートしている前提
- バックエンド側での `id_token` JWT 署名検証（`iss`, `aud`, `exp`, `nonce`）が必須である旨
- HTTPS 通信による中間者攻撃対策と、改竄時のバックエンド側検証による防御
- フロントエンドでの `id_token` デコードは現時点では不要、将来的には `jose` パッケージ検討

### C-2. トークンエンドポイントのパス不整合（/oauth/token vs /oauth2/token）

**対応内容:**

- SDK 全体でトークンエンドポイントを `/oauth2/token` に統一（既存コードの `will_id_auth_client.dart` に合わせる）
- `WillIdConfig` に `tokenEndpointPath`（デフォルト: `/oauth2/token`）と `authorizeEndpointPath` プロパティを追加し、将来的にパスが異なる環境にも対応可能にした
- `_fetchIdToken()` のコード例を `config.tokenEndpointPath` を使用する形式に修正
- セクション4-2（tcg_verse参照）に、tcg_verse が `/oauth/token` を使用している点と SDK との差異を注記

### C-3. WillIdAuthResult の設計見直し（redirectUri の除去）

**対応内容:**

- `WillIdAuthResult` から `redirectUri` フィールドを削除し、`code` と `codeVerifier` の2フィールド構成に変更
- `BackendAuthClient._fetchIdToken()` で `redirect_uri` は `WillIdConfig.redirectUri` から直接取得する設計に変更
- Phase 1 のステップ2にも反映
- `lib/src/models/will_id_auth_result.dart` に独立ファイルとして配置することを明記（L-2 も同時対応）

### C-4. http→dio 移行のテスト影響

**対応内容:**

- セクション3-1に `dio` 移行の理由を追記（tcg_verse との統一、インターセプター機能の活用）
- セクション3-3に `BackendAuthClient` コンストラクタの変更（`http.Client?` → `Dio?`）を明記
- セクション7-2（モックの方針）を大幅拡充:
  - `http_mock_adapter` パッケージ（`^0.6.1`）を `dev_dependencies` に追加する方針を明記
  - `DioAdapter` を使ったモックのコード例（正常系・エラーケース）を追加
  - 既存テストの書き直し対象ファイルを具体的に列挙

---

## 中程度（Medium）8件の対応

### M-1. StateNotifier → Notifier/AsyncNotifier への移行

**対応内容:**

- セクション1の変更の核心テーブルを「StateNotifier 1個パターン」→「AsyncNotifier 1個パターン」に修正
- セクション3-6 を `AsyncNotifier` ベースに全面書き直し（`AsyncNotifierProvider` の定義例を追加）
- セクション3-7 のプロバイダー名を `willIdAuthNotifierProvider` → `willIdAuthProvider`（AsyncNotifierProvider）に変更
- Phase 3, Phase 5 の記述も `AsyncNotifier` に統一
- tcg_verse が `StateNotifier` を使用している事情は認めつつ、SDK は新規コードのため最新パターンを採用する理由を記載

### M-2. InAppWebView 設定の詳細追加

**対応内容:** セクション3-10 として `will_id_config.dart` の変更詳細を新設。以下の設定項目を追加:

- `webViewUserAgent`（User-Agent カスタマイズ）
- `webViewJavaScriptEnabled`（JavaScript 有効/無効、デフォルト: true）
- `webViewCookieEnabled`（Cookie 有効/無効、デフォルト: true）
- `webViewCustomSettings`（InAppWebViewSettings をそのまま渡す上級者向けオプション）

### M-3. token_storage の扱い明確化

**対応内容:**

- `token_storage.dart` を削除ファイル一覧（セクション2-3）に追加
- 削除理由（`WillIdAuthClient` 削除に伴い使用箇所がなくなるため）を明記
- Phase 4 のステップ14に `token_storage.dart` 削除を追加
- セクション6-1 の API 変更テーブルに `TokenStorage` クラスの削除を追加
- エクスポート整理（セクション3-8）に `token_storage.dart` の削除を追加

### M-4. auth_exception の拡張計画

**対応内容:** セクション3-11 として `auth_exception.dart` の変更詳細を新設。以下の例外クラスを追加:

- `TokenExchangeException` — Step1 のトークンリクエスト失敗
- `MissingIdTokenException` — id_token がレスポンスに含まれない
- `BackendAuthException` — Step2 のバックエンド送信失敗
- `AlreadyLinkedException` — 409 Conflict（既に連携済み）
- `UnlinkPermissionException` — 連携解除時の権限エラー
- `AuthorizationTimeoutException` — WebView のタイムアウト
- `NetworkException` — Dio の接続エラーラップ

Phase 1 のステップ5、テスト方針にも反映。

### M-5. WebView のライフサイクル管理

**対応内容:** セクション3-2 に以下を追記:

- `dispose()` での `InAppWebViewController.dispose()` 呼び出し
- `WidgetsBindingObserver` による `didChangeAppLifecycleState` 対応（pause/resume）
- `timeout` パラメータによるタイムアウト処理
- `onLoadError` / `onLoadHttpError` によるネットワークエラー時のフォールバックUI
- Phase 2 のステップ7にライフサイクル管理の実装を追記

### M-6. freezed モデルの方針統一

**対応内容:** セクション3-4 に freezed 方針を明記:

- `AppSession` — 手書き plain class 維持（移行コスト対効果が低い、手動 `copyWith` で対応）
- `WillIdAuthState` — freezed 使用（状態遷移で `copyWith` 多用のため）
- `WillIdAuthResult` — plain class（フィールドが少なく freezed 不要）
- `WillIdAuthState` の freezed 定義例をセクション3-6 に追加

### M-7. エラーリカバリー戦略

**対応内容:** セクション3-6 に状態遷移テーブルを追加。全6メソッドの正常系・異常系の遷移を定義:

- `build()`: 復元失敗時は `unauthenticated`（破損データ削除）
- `loginWithWillIdResult()`: 失敗時は `unauthenticated` + `error`
- `logout()`: 常に `unauthenticated`（バックエンド通知失敗はログのみ）
- `linkWillId()`: 失敗時は `authenticated` 維持 + `error`（409 = `AlreadyLinkedException`）
- `unlinkWillId()`: 失敗時は `authenticated` 維持 + `error`
- `refreshWillIdStatus()`: 失敗時は古い値を維持（サイレント失敗）
- リトライポリシー: SDK にはリトライを組み込まず、利用者がカスタム Dio で対応可能とする

### M-8. iOS/Android プラットフォーム設定手順

**対応内容:** Phase 6 を「ドキュメント・プラットフォーム設定」に改名し、以下を追記:

- iOS: Podfile の minimum deployment target、Info.plist の NSAppTransportSecurity、CFBundleURLTypes
- Android: build.gradle の minSdkVersion、AndroidManifest.xml の INTERNET パーミッション、usesCleartextTraffic、ProGuard ルール

---

## 軽微（Minor）の副次的対応

| 指摘 | 対応状況 |
|------|---------|
| L-1. PKCE code_verifier の生成方式 | 対応済み — 既存の64文字方式を維持する方針を明記 |
| L-2. WillIdAuthResult のファイルパス不統一 | 対応済み — `lib/src/models/will_id_auth_result.dart` に配置を明記 |
| L-3. isLoginMode の用途不明確 | 対応済み — `WillIdAuthState` から除外し、アプリ側で管理する方針を明記 |
| L-4. will_id_config_provider の扱い | 未対応（影響軽微、実装時に判断） |
| L-5. dio のバージョン指定 | 未対応（実装時に最新バージョンを確認して更新） |
| L-6. tcg_verse 参照パスのハードコード | 対応済み — セクション4 冒頭に参照時点の注記を追加 |
| L-7. supporter_status / will_id_user の freezed ファイル | 未対応（影響軽微、Phase 4 での削除時に判断） |
