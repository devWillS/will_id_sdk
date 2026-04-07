# SDK修正方針ドキュメント 最終レビュー結果（Iteration 2）

> レビュー日: 2026-04-07
> 対象: `docs/sdk_revision_plan.md`（Rev.1 — レビュー指摘反映済み）
> 前回レビュー: `docs/sdk_revision_review_1.md`（重大4件・中程度8件・軽微7件）
> 修正サマリー: `docs/sdk_revision_fix_1.md`
> レビュアー: Claude（最終レビュー）

---

## 1. Iteration 1 指摘事項の修正確認

### 重大（Critical）4件 — 全件修正済み

| ID | 指摘内容 | 修正状況 | 評価 |
|----|---------|---------|------|
| C-1 | フロントエンドでの id_token 取得のセキュリティ前提条件が未記載 | セクション1に「セキュリティ前提条件」サブセクションを新設。Public Client 前提、バックエンド JWT 署名検証（iss/aud/exp/nonce）必須、HTTPS/TLS による中間者攻撃対策、将来の jose パッケージ検討を明記 | **十分** |
| C-2 | トークンエンドポイントのパス不整合（/oauth/token vs /oauth2/token） | `/oauth2/token` に統一。`WillIdConfig` に `tokenEndpointPath` プロパティ追加（デフォルト: `/oauth2/token`）。tcg_verse との差異をセクション4-2に注記 | **十分** |
| C-3 | WillIdAuthResult に redirectUri を持たせる設計の問題 | `redirectUri` を削除し `code` + `codeVerifier` の2フィールド構成に変更。`BackendAuthClient` が `WillIdConfig.redirectUri` から直接取得する設計に変更 | **十分** |
| C-4 | http→dio 移行の影響範囲が過小評価 | 移行理由を明記。`http_mock_adapter`（^0.6.1）の導入方針、`DioAdapter` を使ったモックのコード例（正常系・エラーケース）、書き直し対象テストファイルの列挙を追加 | **十分** |

### 中程度（Medium）8件 — 全件修正済み

| ID | 指摘内容 | 修正状況 | 評価 |
|----|---------|---------|------|
| M-1 | StateNotifier は非推奨、Notifier/AsyncNotifier へ移行すべき | `AsyncNotifier` ベースに全面書き直し。`AsyncNotifierProvider` 定義例を追加。tcg_verse との差異説明あり | **十分** |
| M-2 | InAppWebView 設定の詳細が未記載 | セクション3-10を新設。`webViewUserAgent`, `webViewJavaScriptEnabled`, `webViewCookieEnabled`, `webViewCustomSettings` の4項目を定義 | **十分** |
| M-3 | token_storage の扱いが不明 | 削除ファイル一覧（2-3）、Phase 4ステップ14、セクション6-1 API変更テーブル、エクスポート整理に反映。削除理由も明記 | **十分** |
| M-4 | auth_exception の拡張が未計画 | セクション3-11を新設。7つの例外クラス（TokenExchangeException, MissingIdTokenException, BackendAuthException, AlreadyLinkedException, UnlinkPermissionException, AuthorizationTimeoutException, NetworkException）を定義 | **十分** |
| M-5 | WebView のライフサイクル管理が未記載 | セクション3-2に dispose/バックグラウンド対応/タイムアウト/エラーUIの方針を追記。Phase 2ステップ7にも反映 | **十分** |
| M-6 | freezed モデルの扱いが不統一 | セクション3-4に方針を明記。AppSession=手書き維持、WillIdAuthState=freezed使用、WillIdAuthResult=plain class。判断理由も記載 | **十分** |
| M-7 | エラーリカバリー戦略が未定義 | セクション3-6に全6メソッドの状態遷移テーブルを追加。リトライポリシー（SDK組み込みなし、カスタムDioで対応）も明記 | **十分** |
| M-8 | iOS/Android プラットフォーム設定が未記載 | Phase 6を「ドキュメント・プラットフォーム設定」に改名し、iOS（Podfile, Info.plist, CFBundleURLTypes）、Android（minSdkVersion, AndroidManifest, ProGuard）の設定手順を追加 | **十分** |

### 軽微（Minor）7件の対応状況

| ID | 対応状況 |
|----|---------|
| L-1 | 対応済み — 既存の64文字方式を維持する方針を明記 |
| L-2 | 対応済み — `lib/src/models/will_id_auth_result.dart` に配置を明記 |
| L-3 | 対応済み — `isLoginMode` を `WillIdAuthState` から除外 |
| L-4 | 未対応（影響軽微、実装時に判断）— 許容 |
| L-5 | 未対応（実装時に最新バージョンを確認）— 許容 |
| L-6 | 対応済み — セクション4冒頭に参照時点の注記を追加 |
| L-7 | 未対応（Phase 4での削除時に判断）— 許容 |

---

## 2. 修正により新たに生じた問題

### 新規指摘（軽微のみ）

#### N-1. WillIdConfig が flutter_inappwebview の型に直接依存（軽微）

**該当箇所:** セクション3-10 `WillIdConfig`

```dart
final InAppWebViewSettings? webViewCustomSettings;
```

`WillIdConfig` はモデル層のクラスだが、`InAppWebViewSettings` は `flutter_inappwebview` パッケージ固有の型。これにより、`WillIdConfig` をインポートするだけで `flutter_inappwebview` パッケージへの依存が発生する。SDK全体が `flutter_inappwebview` に依存しているため実害はないが、将来的に WebView 実装を差し替える場合の障壁になる。

**推奨対応:** 実装時に `Map<String, dynamic>?` に変更するか、現状維持でも問題なし。実装着手をブロックする問題ではない。

#### N-2. _fetchIdToken のコード例に null チェックが欠如（軽微）

**該当箇所:** セクション3-3

```dart
return response.data['id_token'] as String;
```

`id_token` が null の場合に `TypeError` ではなく `MissingIdTokenException`（M-4で追加）をスローすべきだが、コード例に null チェックが含まれていない。テスト方針（7-1）には `MissingIdTokenException` のテストが記載されているため、実装時に対応されることは明らか。

**推奨対応:** 実装時に null チェックを追加すれば十分。計画書のコード例はあくまで概要であり、問題なし。

#### N-3. AsyncValue と WillIdAuthStatus の二重状態管理（軽微）

**該当箇所:** セクション3-6

`AsyncNotifierProvider` の戻り値型は `AsyncValue<WillIdAuthState>` となり、`AsyncValue` 自体が loading/error/data の状態を持つ。その内側の `WillIdAuthState` にも `WillIdAuthStatus`（initial/loading/authenticated/unauthenticated）がある。消費側で `ref.watch(willIdAuthProvider)` した際に `AsyncValue.when()` と `WillIdAuthStatus` のどちらを参照すべきか混乱する可能性がある。

**推奨対応:** 実装時に `willIdAuthProvider` の使い方ガイド（Example アプリで `when` パターンを示す）を整備すれば十分。あるいは、`build()` 完了後は `AsyncValue.data` 状態を維持し、状態遷移は内部の `WillIdAuthStatus` で管理する方針を統一する。実装着手をブロックする問題ではない。

#### N-4. build_runner / freezed の dev_dependencies への追加が未記載（軽微）

**該当箇所:** セクション3-1 `pubspec.yaml`

`WillIdAuthState` に freezed を使用する方針（M-6対応）だが、`pubspec.yaml` の変更内容に `freezed`, `freezed_annotation`, `build_runner`, `json_serializable` の追加が記載されていない。既存の SDK で freezed を使用している（`WillIdConfig` 等）なら既に依存に含まれているはずだが、明示的な確認が望ましい。

**推奨対応:** 実装時に既存の `pubspec.yaml` を確認し、不足があれば追加。計画書に一行注記を加えるとなお良い。

---

## 3. 設計全体の一貫性・完全性の評価

### 一貫性: 良好

- **エンドポイントパス:** `/oauth2/token` で統一されており、`WillIdConfig.tokenEndpointPath` による柔軟性も確保されている。
- **状態管理パターン:** `AsyncNotifier` ベースで統一。tcg_verse の `StateNotifier` との差異も明確に説明されている。
- **freezed 方針:** 各クラスの採用/非採用理由が明確で、一貫した判断基準（copyWith の頻度とフィールド数）に基づいている。
- **例外体系:** `AuthException` を基底クラスとした階層構造が整っており、各メソッドがどの例外をスローするかがテスト方針と状態遷移テーブルの両方で確認できる。
- **セキュリティ:** PKCE（64文字方式維持）、CSRF（state パラメータ）、HTTPS前提、バックエンド JWT 検証の記載が一貫している。

### 完全性: 十分

- **ファイル一覧:** 修正・新規・削除の全ファイルが網羅されている。token_storage.dart の追加（M-3）も反映済み。
- **Phase 構成:** Phase 1〜6 の依存順序が正しく、各Phase でビルドが通る設計。
- **破壊的変更:** API変更、プロバイダー変更、依存パッケージ変更、セッション保存形式、バックエンド影響の5カテゴリが完全。TokenStorage の削除も反映済み。
- **テスト方針:** 単体テスト、モック戦略（DioAdapter コード例付き）、統合テストシナリオ、スコープ外が明確。
- **プラットフォーム設定:** iOS/Android 両方の設定手順がPhase 6に含まれている。

### 残存リスク（実装時の注意点）

1. **Will ID サーバーの実際のエンドポイント確認:** C-2は設計上解決したが、実装前に Will ID サーバー（devwill.net）の実際のパスを確認すること。`tokenEndpointPath` のデフォルト値が正しいか検証が必要。
2. **tcg_verse バックエンドとの疎通テスト:** ペイロード形式の変更（6-5）は tcg_verse バックエンドが `will_id_token` を受け取る前提。実装後に早期の疎通テストを推奨。
3. **旧セッション移行のエッジケース:** 旧形式と新形式が混在する過渡期のテストを十分に行うこと。

---

## 4. Go/No-Go 判定

### 判定: **Go（実装着手可能）**

**理由:**

- Iteration 1 で指摘した重大（Critical）4件は全て適切に修正されている。修正内容は指摘の意図を正確に反映しており、設計上の矛盾や漏れは解消されている。
- 中程度（Medium）8件も全て修正済み。特に M-7（エラーリカバリー戦略）の状態遷移テーブルと M-4（例外クラス定義）は実装者にとって明確な指針となる。
- 新たに検出された問題は軽微（N-1〜N-4）の4件のみで、いずれも実装着手をブロックするものではない。実装フェーズで対応可能。
- 設計全体の一貫性・完全性は良好で、Phase 1 から順に実装を進められる状態にある。

### 実装着手時の推奨アクション

1. Phase 1 開始前に、Will ID サーバーのトークンエンドポイントパス（`/oauth2/token`）が正しいことを実環境で確認する
2. 既存の `pubspec.yaml` で freezed 関連パッケージ（`freezed_annotation`, `build_runner` 等）が含まれていることを確認する（N-4）
3. Phase 2 完了時点で tcg_verse バックエンドとの疎通テストを実施する
4. N-3（二重状態管理）について、Example アプリ（Phase 5）で消費パターンのベストプラクティスを示す

---

## サマリー

| カテゴリ | Iteration 1 | Iteration 2（今回） |
|---------|------------|-------------------|
| 重大（Critical） | 4件 | **0件** |
| 中程度（Medium） | 8件 | **0件** |
| 軽微（Minor/新規） | 7件 | **4件**（全て新規・実装時対応可） |
| **判定** | 修正必要 | **実装着手可能（Go）** |
