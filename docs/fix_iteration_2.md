# TCG Verse × Will ID 統合設計書 — 第2回レビュー修正サマリー

**修正日**: 2026-04-04
**対象ファイル**: `docs/tcg_verse_willid_integration.md`（rev.1 → rev.2）
**レビュー元**: `docs/review_iteration_2.md`

---

## 修正概要

第2回レビューで検出された7件（中程度5件・軽微2件）をすべて設計書に反映した。

---

## 修正一覧

### N-03（重要）: `WillIdUnlinkController` の `is_passwordless` 未定義問題

**方針**: レビューの案B を採用。`is_passwordless` フラグを導入せず、`password` カラムの nullable 化で解決。

**変更内容**:

1. **`WillIdUnlinkController`**: `$user->password !== null && ! $user->is_passwordless` → `$user->password !== null` に簡素化
2. **`WillIdCallbackController`**: 新規ユーザー作成時の `password` を `Str::random(32)` → `null` に変更。ランダムパスワードでは「パスワード設定済み」と誤判定されるため
3. **マイグレーション**: `password` カラムの nullable 化マイグレーションを追加（`email` の nullable 化と同じブロック）
4. **Phase 2 変更点まとめ**: `password` nullable 化の行を追加
5. **未解決事項**: パスワードレスアカウントの項目を「解決済み（N-03）」に更新

---

### N-02: `WillIdLinkController` の TOCTOU レースコンディション

**変更内容**: `update()` を `try/catch` で囲み、`QueryException` の unique 制約違反（`Duplicate entry` / `UNIQUE constraint`）時に 409 Conflict を返すよう修正。`WillIdCallbackController` と同等のエラーハンドリングに統一。

---

### N-05: コールバック新規ユーザー作成の競合リクエスト対策

**変更内容**: `User::create()` を `try/catch` で囲み、`will_id_sub` の unique 制約違反時に既存ユーザーを再取得してトークン発行を継続する。ダブルタップ等による同一 `sub` の競合リクエストで 500 エラーが返されることを防止。

---

### N-01: `allowed_algorithms` config の不整合

**方針**: レビューの案A を採用（シンプルで推奨）。

**変更内容**: `config/willid.php` から `'allowed_algorithms' => ['RS256']` を削除し、RS256 固定である旨と将来の拡張方法をコメントで明記。コード上で `new Sha256()` がハードコードされている実態と config の不整合を解消。

---

### N-04: `WillIdStatusController` のスケルトン欠落

**変更内容**: `GET /api/auth/willid/status` のレスポンス仕様の直後に、他の3つのコントローラーと同等の「コントローラースケルトン（N-04）」セクションを追加。`WillIdStatusController::__invoke()` の実装コードを記載。

---

### N-06: JWT 認証失敗ログの不完全

**変更内容**:

1. `HybridAuth::authenticateViaWillId()` の `catch (WillIdTokenException)` ブロックに `Log::info('Will ID JWT 認証失敗', ...)` を追加
2. `HybridAuth` クラスの `use` 文に `Illuminate\Support\Facades\Log` を追加

これにより、`WillIdService::parseAndValidate()` で直接スローされるケース（kid 不一致など）も含め、全ての JWT 認証失敗がログに記録される。

---

### N-07: `generateUniqueIdentifier()` のリトライなし

**変更内容**: `do...while` ループを `for` ループ（最大3回）に変更。3回の試行すべてで衝突した場合は `RuntimeException` をスローする安全策を追加。`Str::random(12)` のエントロピーにより実運用での衝突確率は極めて低いが、堅牢性のための措置。

---

## 設計書のバージョン情報

| 項目 | 値 |
|---|---|
| 改訂番号 | rev.2 |
| 改訂日 | 2026-04-04 |
| 反映レビュー | 第2回レビュー（N-01 〜 N-07） |
| 前回改訂 | rev.1（第1回レビュー 21件反映） |

## 累計修正件数

| レビュー回 | 重大 | 中程度 | 軽微 | 合計 |
|---|---|---|---|---|
| 第1回 | 5 | 9 | 7 | 21 |
| 第2回 | 0 | 5 | 2 | 7 |
| **累計** | **5** | **14** | **9** | **28** |
