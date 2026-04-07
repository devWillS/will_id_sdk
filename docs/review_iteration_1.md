# TCG Verse × Will ID 統合設計書 — レビュー（第1回）

**レビュー日**: 2026-04-04
**対象ファイル**: `docs/tcg_verse_willid_integration.md`
**レビュアー**: Claude Opus 4.6

---

## 総合評価

設計書として全体的に高い完成度を持つ。DB マイグレーションからミドルウェア、コントローラー、モデル、設定ファイル、テスト方針、移行計画まで一貫した構成で網羅されており、実装者がこのドキュメントを起点に作業を開始できる水準にある。一方で、セキュリティ面の重大な懸念（メール自動紐付けによるアカウント乗っ取りリスク）と、ライブラリ API の互換性問題が確認されたため、実装前の対処が必須である。

---

## 重大な問題（実装に支障がある）

### C-01: JWT ヘッダーの Base64URL デコードが不正

**該当箇所**: `HybridAuth::authenticateViaWillId()` 内の JWT ヘッダーデコード処理

```php
$headerJson = json_decode(
    base64_decode(explode('.', $token)[0]),
    true
);
```

**問題**: JWT は Base64URL エンコーディングを使用しており（RFC 7515）、標準の `base64_decode()` では `-` → `+`、`_` → `/` の変換やパディング補完が行われない。特定の `kid` 値を含むヘッダーでデコードに失敗し、`$kid` が `null` になる可能性がある。

**修正案**:
```php
$headerB64 = explode('.', $token)[0];
$headerJson = json_decode(
    base64_decode(strtr($headerB64, '-_', '+/')),
    true
);
```

もしくは lcobucci/jwt のパーサーに kid 取得も委譲する設計に変更する（C-03 参照）。

---

### C-02: Sanctum ガードの直接呼び出しがミドルウェアパイプラインをバイパスしている

**該当箇所**: `HybridAuth::handle()` の Sanctum 分岐

```php
$guard = Auth::guard('sanctum');
$user = $guard->user();
```

**問題**: `Auth::guard('sanctum')->user()` は Sanctum のガードインスタンスからユーザーを取得するだけで、Sanctum ミドルウェア（`EnsureFrontendRequestsAreStateful` 等）が本来行うリクエスト前処理をバイパスする。API トークン認証のみであれば動作するが、SPA 認証も使っている場合は問題になりうる。

**修正案**: API トークン認証のみの前提であることをドキュメントに明記するか、SPA 認証も考慮する場合は Sanctum のステートフル処理を組み込む。

---

### C-03: `WillIdService` クラスが未定義

**該当箇所**: コントローラースケルトン内の `$this->willIdService->verifyToken()`

**問題**: `WillIdCallbackController` と `WillIdLinkController` の両方で `$this->willIdService->verifyToken()` を呼び出しているが、`WillIdService` クラスの定義・インターフェース・コンストラクタインジェクションの方法がドキュメントに含まれていない。実装チェックリストの手順 6 で「WillIdService クラスを作成」と記載があるが、設計の詳細がない。

さらに、`HybridAuth` ミドルウェアに JWT 検証ロジックが直接実装されており、`WillIdService` にも同等のロジックが必要となるため、ロジックの二重管理が発生する。

**修正案**: JWT 検証ロジックを `WillIdService` に集約し、ミドルウェアとコントローラーの両方から利用するように設計を統一する。`WillIdService` のクラス設計（メソッドシグネチャ、例外の種類、戻り値の型）をドキュメントに明記する。

---

### C-04: `lcobucci/jwt` のダミー秘密鍵指定が v5.x で動作しない可能性

**該当箇所**: `HybridAuth::authenticateViaWillId()` 内

```php
$config = Configuration::forAsymmetricSigner(
    new Sha256(),
    InMemory::plainText(''), // 検証のみなので秘密鍵は不要（ダミー）
    $publicKey
);
```

**問題**: lcobucci/jwt v5.x では `InMemory::empty()` が廃止されており、空文字列 `''` を `InMemory::plainText()` に渡すと `InvalidKeyProvided` 例外がスローされる。

**修正案**: `InMemory::plainText('unused-signing-key')` など任意の非空文字列を使用し、コメントで検証専用である旨を補足する。

---

### C-05: コールバックエンドポイントのメールアドレスによる自動紐付けにアカウント乗っ取りリスク

**該当箇所**: `WillIdCallbackController::__invoke()` のメール一致による紐付け処理

```php
if (! $user && $email) {
    $user = User::where('email', $email)->first();
    $user?->update([
        'will_id_sub'       => $sub,
        'will_id_linked_at' => now(),
    ]);
}
```

**問題**:

1. **アカウント乗っ取りリスク**: Will ID 側でメールアドレスが検証済みかどうか（`email_verified` クレーム）を確認していない。攻撃者が未検証のメールアドレスで Will ID アカウントを作成し、既存ユーザーのアカウントに紐付けることが可能。
2. **レースコンディション**: 同一メールアドレスに対して同時に複数リクエストが来た場合、DB トランザクションで保護されていないため不整合が発生する可能性がある。

**修正案**:

1. JWT の `email_verified` クレームが `true` であることを検証してからメール一致紐付けを行う。
2. 紐付け処理全体を `DB::transaction()` で囲み、`will_id_sub` の unique 制約エラーをキャッチする。

---

## 中程度の問題（改善推奨）

### M-01: config 値が実装コードで使用されていない

**該当箇所**: `config/willid.php` の `clock_skew`、`jwks_cache_ttl`、`allowed_algorithms`

**問題**:

- `clock_skew`（30秒）が定義されているが、ミドルウェアの `StrictValidAt(SystemClock::fromUTC())` にはクロックスキューが渡されていない。
- `jwks_cache_ttl` が定義されているが、ミドルウェアでは `3600` がハードコードされている。
- `allowed_algorithms` が定義されているが、`Sha256` がハードコードされている。

**修正案**:
```php
new StrictValidAt(
    SystemClock::fromUTC(),
    new \DateInterval('PT' . config('willid.clock_skew', 30) . 'S')
),

Cache::remember('willid_jwks', config('willid.jwks_cache_ttl', 3600), function () {
```

---

### M-02: JWKS キャッシュに鍵ローテーション対応の仕組みがない

**該当箇所**: `HybridAuth::getJwks()` および `authenticateViaWillId()`

**問題**: JWT の `kid` が JWKS キャッシュに存在しない場合、即座に認証失敗となる。Will ID サーバーが鍵ローテーションを行った場合、キャッシュ TTL（1時間）が切れるまで新しい鍵で署名された JWT はすべて拒否される。

**修正案**: `kid` がキャッシュ内に見つからない場合にキャッシュをクリアして JWKS を再取得する（リトライは 1 回に制限）。

---

### M-03: コールバックエンドポイントにレート制限がない

**該当箇所**: `POST /api/auth/willid/callback`

**問題**: 認証不要のエンドポイントであり、JWT 検証は CPU/ネットワーク負荷が高い。レート制限がない場合、DoS 攻撃のベクターとなりうる。

**修正案**: Laravel の `throttle` ミドルウェアを適用する。

```php
Route::post('callback', WillIdCallbackController::class)
     ->middleware('throttle:30,1');
```

---

### M-04: `Auth::login($user)` がセッションドライバーに依存する

**該当箇所**: `HybridAuth::handle()` 内の JWT 認証成功後

```php
Auth::login($user);
$request->setUserResolver(fn () => $user);
```

**問題**: `Auth::login()` はデフォルトで SessionGuard を使用し、セッションへの書き込みを試みる。API 専用のステートレス認証であれば `Auth::setUser($user)` のみで十分。

**修正案**: `Auth::setUser($user)` に変更する。

---

### M-05: `generateUniqueIdentifier()` と `formatUser()` メソッドが未定義

**該当箇所**: `WillIdCallbackController::__invoke()` 内

**問題**: いずれもコントローラースケルトン内で呼び出されているが、定義・シグネチャ・既存コードとの関係が記載されていない。実装者が既存コードベースを調査する必要がある。

**修正案**: 既存の共通メソッド/Trait/API Resource を参照している旨を明記するか、このドキュメント内で定義する。

---

### M-06: 新規ユーザー作成時のフォールバックメールアドレスが不適切

**該当箇所**: `WillIdCallbackController::__invoke()` 内

```php
'email' => $email ?? $sub . '@willid.local',
```

**問題**: `.local` TLD はメール配信不可のため、パスワードリセットや通知メールが送信できない。また `$sub` に特殊文字（`|` 等）が含まれうるため、RFC 5321 準拠のメールアドレスにならない場合がある。

**修正案**: `email` カラムを nullable にすることを検討するか、Will ID ユーザーには必ず email クレームが存在する前提を Will ID サーバー側の仕様として確認・明記する。

---

### M-07: JWKS 取得失敗時のフォールバックがない

**該当箇所**: `HybridAuth::getJwks()`

**問題**: Will ID サーバーがダウンしている場合、JWKS 取得が失敗し、キャッシュが空であれば全ての JWT 認証が不可能になる。さらに `$response->throw()` が `Cache::remember` のコールバック内で例外をスローするとキャッシュは保存されない。加えて `catch (\Throwable)` で例外が握り潰されるため、障害検知が困難。

**修正案**: stale-while-revalidate パターンを導入し、既存キャッシュがある場合は JWKS 取得失敗時にキャッシュを延長する。また `Log::warning()` を追加してエラーを記録する。

---

### M-08: `sub` クレームが null/空文字の場合の検証がない

**該当箇所**: `HybridAuth::authenticateViaWillId()` 内

```php
$sub = $jwt->claims()->get('sub');
return User::where('will_id_sub', $sub)->first();
```

**問題**: `$sub` が `null` の場合、`User::where('will_id_sub', null)->first()` が実行され、`will_id_sub` が NULL の既存ユーザー（未連携ユーザー）の最初の 1 人が認証されてしまう。

**修正案**: `$sub` が null/空文字の場合は即座に `null` を返す。

```php
$sub = $jwt->claims()->get('sub');
if (empty($sub)) {
    return null;
}
```

---

### M-09: Will ID 連携解除エンドポイントが設計に含まれていない

**該当箇所**: User モデルの `unlinkWillId()` メソッド / 未解決事項

**問題**: `unlinkWillId()` メソッドは定義されているが、対応するコントローラー・エンドポイント・処理フローの設計がない。ログイン手段喪失防止のバリデーション（コメントのみ記載）も実装されていない。

**修正案**: 連携解除の要否を決定し、必要であればエンドポイント設計を追加する。不要であれば `unlinkWillId()` メソッドを削除するか、将来実装として明示的にマークする。

---

## 軽微な問題（あれば良い程度）

### L-01: テストの Composer パッケージに記載の矛盾

**該当箇所**: セクション 7 冒頭

```bash
composer require --dev firebase/php-jwt
```

> テスト内では `lcobucci/jwt` を使って署名済みの偽 JWT を生成する。

**問題**: `firebase/php-jwt` を require しつつ、説明では `lcobucci/jwt` を使うと記載している。`lcobucci/jwt` は本体の依存として既にインストールされるため、`firebase/php-jwt` の追加は不要。

---

### L-02: マイグレーションファイル名の日付が不完全

**該当箇所**: `2026_04_XX_000000_add_will_id_to_users_table.php`

**問題**: `XX` がプレースホルダーのまま。設計書として問題ないが、`artisan make:migration` で生成される旨の注記があると親切。

---

### L-03: エラーレスポンスのメッセージが日本語ハードコード

**該当箇所**: ミドルウェア・コントローラーのエラーメッセージ全般

**問題**: 国際化対応が将来必要になった場合に修正コストが発生する。

**修正案**: Laravel の `__()` ヘルパーで管理することを推奨。ただし日本語圏のみが対象であれば優先度は低い。

---

### L-04: `will_id_linked` がレスポンスに含まれるがモデルに未定義

**該当箇所**: `WillIdCallbackController` のレスポンス例

**問題**: `"will_id_linked": true` がレスポンスに含まれているが、`User` モデルの `$appends` や Accessor としての定義が記載されていない。`isWillIdLinked()` メソッドは存在するが、API Resource やアクセサとして公開する方法が不明。

---

### L-05: `password` カラムにランダム文字列を設定する方針の明確化が必要

**該当箇所**: 新規ユーザー作成処理

**問題**: ランダムパスワードはハッシュ化されて保存されるため直接のセキュリティリスクはないが、パスワードリセットフローでユーザーが「自分が設定していないパスワード」を変更できてしまう。未解決事項に記載はあるが、パスワードレスアカウントの概念を明示的に設計に組み込むことが望ましい。

---

### L-06: JWT の `alg` ヘッダー検証の記載がない

**該当箇所**: JWT 検証処理

**問題**: lcobucci/jwt の `SignedWith` 制約が内部的に `alg` ヘッダーの一致を検証するため、アルゴリズム混同攻撃は防がれる。しかし、この防御がライブラリの挙動に依存している旨をドキュメントに明記しておくと、実装者の安心材料になる。

---

### L-07: `X-Device-Id` ヘッダーのサニタイズが未記載

**該当箇所**: `WillIdCallbackController::__invoke()` 内

```php
$deviceName = 'willid:' . ($request->header('X-Device-Id') ?? \Illuminate\Support\Str::uuid());
```

**問題**: `X-Device-Id` の長さ制限やサニタイズが未定義。極端に長い文字列が送られた場合の挙動が不明。

---

## 良い点（維持すべき点）

### G-01: ハイブリッド認証のアーキテクチャ設計

Sanctum 認証を維持したまま Will ID JWT を並行サポートする設計は、既存ユーザーへの影響を最小化しながら段階的に移行できる。処理フロー図が明確で、トークン種別の判定ロジック（ドットの数による JWT 判定）もシンプルで理解しやすい。

### G-02: フェーズ分けされた移行計画

Phase 1〜4 の明確な移行フェーズと、各フェーズでの変更点マトリクスにより、チーム全体で移行の見通しを共有できる。Phase 4（Sanctum 完全廃止）の具体的手順も事前に整理されている。

### G-03: 実装チェックリスト

推奨実装順序が依存関係を考慮した具体的なステップで記載されており、実装者がそのまま作業に着手できる。

### G-04: 未解決事項の透明性

実装前に確認すべき事項（Will ID サーバー URL、クライアント ID、JWT クレーム仕様等）が明確にリストアップされており、設計段階での判断保留事項が透明化されている。

### G-05: DB マイグレーションの後方互換性

両カラムを `nullable` にすることで既存ユーザーへの影響をゼロにしている。`down()` メソッドでのロールバック手順も正しい順序で記載されている。

### G-06: テストケースの網羅性

ユニットテスト 9 ケース・結合テスト 10 ケースが定義されており、正常系・異常系の両方をカバーしている。`Http::fake()` による JWKS のモックパターンも実用的。

### G-07: コードスケルトンの品質

PHP 8.1+ の機能を活用しつつ、Laravel の規約に則った命名・構成になっている。コメントも適切。

---

## テスト方針への追加推奨ケース

現在のテストケースに加えて、以下のケースを追加することを推奨する。

| テストケース | 検証内容 |
|---|---|
| `test_jwt_with_null_sub_returns_401` | `sub` クレームが null の JWT → 401（M-08 対応） |
| `test_callback_rejects_unverified_email_linking` | `email_verified: false` の JWT でメール一致紐付けが行われない（C-05 対応） |
| `test_callback_handles_concurrent_email_requests` | 同一メールアドレスへの並列リクエストで不整合が発生しない（C-05 対応） |
| `test_jwks_fetch_failure_uses_cached_keys` | JWKS 取得失敗時にキャッシュ済みの鍵が使用される（M-07 対応） |
| `test_jwks_cache_refresh_on_unknown_kid` | 未知の `kid` 時にキャッシュ再取得が行われる（M-02 対応） |
| `test_callback_rate_limited` | レート制限超過時に 429 が返される（M-03 対応） |
| `test_hybrid_auth_with_verified_middleware` | `hybrid.auth` + `verified` でメール未認証ユーザーが 403 になる |
| `test_makeSignedJwt_helper_implementation` | テストヘルパー自体の動作検証（L-01 対応後） |

---

## レビューサマリー

| 種別 | 件数 |
|---|---|
| 重大な問題 | 5件 |
| 中程度の問題 | 9件 |
| 軽微な問題 | 7件 |
| 良い点 | 7件 |

**実装前に必ず対処すべき項目（優先度順）**:

1. **C-05** — email 自動紐付けによるアカウント乗っ取り（`email_verified` クレーム確認の必須化 + DB トランザクション）
2. **C-01** — Base64URL デコード未対応（JWT ヘッダーのパース失敗）
3. **C-04** — lcobucci/jwt v5.x のダミー秘密鍵問題（空文字列で例外発生）
4. **C-03** — WillIdService クラスの設計不足（検証ロジックの二重管理）
5. **C-02** — Sanctum ガードバイパス問題（API トークン専用の前提明記または修正）
6. **M-08** — `sub` が null の JWT で未連携ユーザーが認証される
