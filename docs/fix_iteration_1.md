# 第1回レビュー指摘 修正サマリー

**修正日**: 2026-04-04
**対象ファイル**: `docs/tcg_verse_willid_integration.md`

---

## 修正概要

レビュー（第1回）で指摘された全21件（重大5件・中程度9件・軽微7件）を設計書に反映した。

---

## 重大な問題（5件）

### C-01: Base64URL デコードの修正

JWT ヘッダーのデコード処理を `base64_decode()` から `base64_decode(strtr($headerB64, '-_', '+/'))` に変更。RFC 7515 準拠の Base64URL デコードを行うようにした。この処理は `WillIdService::parseAndValidate()` に集約。

### C-02: Sanctum ガードのバイパス問題への対応

HybridAuth ミドルウェアの Sanctum 分岐が **API トークン認証のみ** を前提としていることを設計書に明記。SPA 認証が必要な場合の対応方法を未解決事項に追加。

### C-03: WillIdService クラスの設計追加

新規セクション「2. WillIdService — JWT 検証ロジックの集約」を追加。以下を定義した:

- `WillIdService` クラス（メソッドシグネチャ・例外・戻り値の型）
- `WillIdTokenException` 例外クラス
- `HybridAuth` ミドルウェアとコントローラーの両方が `WillIdService` を DI で利用する設計

これにより JWT 検証ロジックの二重管理を解消。

### C-04: lcobucci/jwt v5.x 互換性の修正

`InMemory::plainText('')` を `InMemory::plainText('unused-signing-key')` に変更。v5.x で空文字列が `InvalidKeyProvided` 例外をスローする問題を回避。検証専用である旨のコメントを付記。

### C-05: email_verified クレームの確認追加

- メール一致による自動紐付け処理に `email_verified == true` の条件を追加。未検証メールでのアカウント乗っ取りを防止。
- 紐付け処理全体を `DB::transaction()` + `lockForUpdate()` で保護し、レースコンディションを防止。
- `will_id_sub` の unique 制約違反を catch して 409 を返す処理を追加。
- 新規ユーザー作成時の `email_verified_at` も `email_verified` クレームに基づいて設定するように変更。

---

## 中程度の問題（9件）

### M-01: config 値のハードコード排除

`StrictValidAt` に `config('willid.clock_skew')` を反映。JWKS キャッシュ TTL も `config('willid.jwks_cache_ttl')` を使用するように変更。

### M-02: JWKS 鍵ローテーション対応

`WillIdService` に `refreshJwks()` メソッドを追加。`kid` がキャッシュにない場合、キャッシュをクリアして1回だけ再取得する。

### M-03: コールバックエンドポイントのレート制限

`POST /api/auth/willid/callback` に `throttle:30,1` ミドルウェアを適用。エンドポイント一覧にもレート制限カラムを追加。

### M-04: Auth::login() → Auth::setUser() への変更

ステートレス API 認証に適した `Auth::setUser()` に変更。セッション書き込みの副作用を排除。

### M-05: generateUniqueIdentifier() / formatUser() の定義

- `generateUniqueIdentifier()` を `User` モデルの static メソッドとして定義。
- `formatUser()` を `User::toApiResponse()` インスタンスメソッドに改名して定義。

### M-06: フォールバックメールアドレスの修正

`$sub . '@willid.local'` を廃止。email が null の場合はそのまま null を保存する設計に変更。email カラムの nullable 化マイグレーションを追加。

### M-07: JWKS 取得失敗時のフォールバック

stale-while-revalidate パターンを導入:
- 正常取得時に stale キャッシュ（TTL 24時間）も保存
- 取得失敗時は stale キャッシュへフォールバック
- `Log::warning()` でエラーを記録（障害検知用）

### M-08: sub が null/空文字の JWT の処理

`WillIdService::verifyToken()` で `$sub` が `empty()` の場合は `WillIdTokenException` をスロー。未連携ユーザーが誤って認証される問題を防止。

### M-09: Will ID 連携解除エンドポイントの追加

`DELETE /api/auth/willid/link` エンドポイントと `WillIdUnlinkController` を設計に追加。ログイン手段喪失防止のバリデーション（パスワード or 既存トークンの確認）を含む。

---

## 軽微な問題（7件）

### L-01: テスト Composer パッケージの矛盾修正

`composer require --dev firebase/php-jwt` を削除。テストでも `lcobucci/jwt`（本体依存）を使用する旨を明記。

### L-02: マイグレーションファイル名の注記追加

`artisan make:migration` で日付が自動生成される旨の注記を追加。

### L-03: エラーメッセージの国際化対応

全エラーメッセージを Laravel の `__()` ヘルパーで囲み、将来の国際化対応に備えた。

### L-04: will_id_linked Accessor の定義

User モデルに `willIdLinked` Accessor を定義し、`$appends` への追加方法を明記。

### L-05: パスワードレスアカウントの方針明記

`is_passwordless` フラグの検討を未解決事項に追加。連携解除時のバリデーションで考慮するように設計。

### L-06: alg ヘッダー検証の説明追加

`SignedWith` 制約がアルゴリズム混同攻撃を防御する仕組みを WillIdService セクションの補足として追記。

### L-07: X-Device-Id のサニタイズ

`Str::limit()` で最大255文字に制限する処理を追加。

---

## テストケースの追加

レビューで推奨された8件のテストケースを全て反映:

| 追加テストケース | 対応指摘 |
|---|---|
| `test_jwt_with_null_sub_returns_401` | M-08 |
| `test_callback_rejects_unverified_email_linking` | C-05 |
| `test_callback_handles_concurrent_email_requests` | C-05 |
| `test_jwks_fetch_failure_uses_cached_keys` | M-07 |
| `test_jwks_cache_refresh_on_unknown_kid` | M-02 |
| `test_callback_rate_limited` | M-03 |
| `test_hybrid_auth_with_verified_middleware` | — |
| `test_makeSignedJwt_helper_produces_valid_jwt` | L-01 |

さらに以下の2件も追加:

| 追加テストケース | 対応指摘 |
|---|---|
| `test_unlink_removes_will_id` | M-09 |
| `test_unlink_rejects_when_no_alternative_login` | M-09 |

---

## 構成変更

| 変更 | 内容 |
|---|---|
| セクション追加 | 「2. WillIdService」を新設し、旧セクション番号を繰り下げ |
| エンドポイント追加 | `DELETE /api/auth/willid/link`（連携解除） |
| チェックリスト更新 | WillIdTokenException 作成ステップの追加、手順番号の更新 |
| 未解決事項更新 | SPA 認証要否・email クレーム必須性・パスワードレスアカウントを追加 |
