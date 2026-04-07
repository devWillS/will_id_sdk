# TCG Verse × Will ID 統合設計書

**対象リポジトリ**: `tcg_verse_backend`（Laravel 12 + Sanctum 4.2）
**作成日**: 2026-04-04
**ステータス**: 設計フェーズ（未実装）
**改訂**: rev.2（2026-04-04 第2回レビュー反映）

---

## 概要

既存の Sanctum トークン認証を維持したまま、Will ID JWT 認証を並行サポートする設計。
移行期間中はどちらのトークンでも同一のエンドポイントへアクセスできる。

```
現状:  クライアント → Sanctum Token → tcg_verse_backend
目標:  クライアント → Sanctum Token  ┐
                                    ├→ HybridAuth → tcg_verse_backend
       クライアント → Will ID JWT    ┘
```

---

## 1. DBマイグレーション設計

### 追加カラム

`users` テーブルに以下の 2 カラムを追加する。

| カラム名 | 型 | 制約 | 説明 |
|---|---|---|---|
| `will_id_sub` | `string(255)` | nullable, unique | Will ID の Subject クレーム（ユーザーの一意識別子） |
| `will_id_linked_at` | `timestamp` | nullable | Will ID 連携が完了した日時 |

### 既存ユーザーへの影響

両カラムとも `nullable` のため、既存ユーザーのレコードは変更なく存在し続ける。
Will ID を連携していないユーザーはこれまで通り Sanctum 認証のみで利用できる。

### マイグレーションファイル

> **注記**: ファイル名の日付部分は `php artisan make:migration add_will_id_to_users_table` で自動生成されるタイムスタンプに置き換わる。以下はテンプレートとして記載する。（L-02）

ファイル名: `2026_04_XX_000000_add_will_id_to_users_table.php`

```php
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            // Will ID の sub クレーム（ユーザー識別子）
            $table->string('will_id_sub', 255)
                  ->nullable()
                  ->unique()
                  ->after('identifier');

            // Will ID 連携完了日時
            $table->timestamp('will_id_linked_at')
                  ->nullable()
                  ->after('will_id_sub');
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->dropUnique(['will_id_sub']);
            $table->dropColumn(['will_id_sub', 'will_id_linked_at']);
        });
    }
};
```

---

## 2. WillIdService — JWT 検証ロジックの集約（C-03）

### 設計方針

JWT 検証ロジックをミドルウェアとコントローラーの双方で重複させず、`WillIdService` に集約する。ミドルウェア（`HybridAuth`）とコントローラー（`WillIdCallbackController` / `WillIdLinkController`）は全てこのサービスを経由する。

### クラス設計

ファイル: `app/Services/WillIdService.php`

```php
<?php

namespace App\Services;

use App\Exceptions\WillIdTokenException;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Lcobucci\Clock\SystemClock;
use Lcobucci\JWT\Configuration;
use Lcobucci\JWT\Signer\Key\InMemory;
use Lcobucci\JWT\Signer\Rsa\Sha256;
use Lcobucci\JWT\Token\Plain;
use Lcobucci\JWT\Validation\Constraint\IssuedBy;
use Lcobucci\JWT\Validation\Constraint\PermittedFor;
use Lcobucci\JWT\Validation\Constraint\SignedWith;
use Lcobucci\JWT\Validation\Constraint\StrictValidAt;

class WillIdService
{
    /**
     * JWT を検証し、クレームを連想配列で返す。
     *
     * @param  string  $token  Will ID が発行した JWT 文字列
     * @return array{sub: string, email: ?string, email_verified: bool, name: ?string}
     *
     * @throws WillIdTokenException  検証失敗時
     */
    public function verifyToken(string $token): array
    {
        $jwt = $this->parseAndValidate($token);

        $sub = $jwt->claims()->get('sub');
        if (empty($sub)) {
            // M-08: sub が null/空文字の JWT は即座に拒否する
            throw new WillIdTokenException('JWT に有効な sub クレームが含まれていません。');
        }

        return [
            'sub'            => $sub,
            'email'          => $jwt->claims()->get('email'),
            'email_verified' => (bool) $jwt->claims()->get('email_verified', false),
            'name'           => $jwt->claims()->get('name'),
        ];
    }

    /**
     * JWT をパース・署名検証・クレーム検証し、Token オブジェクトを返す。
     *
     * @throws WillIdTokenException
     */
    private function parseAndValidate(string $token): Plain
    {
        try {
            // C-01: JWT ヘッダーは Base64URL エンコーディング（RFC 7515）。
            // strtr() で Base64URL → 標準 Base64 に変換してからデコードする。
            $headerB64 = explode('.', $token)[0];
            $headerJson = json_decode(
                base64_decode(strtr($headerB64, '-_', '+/')),
                true
            );
            $kid = $headerJson['kid'] ?? null;

            $jwks = $this->getJwks();

            // M-02: kid がキャッシュ内に見つからない場合、
            // 鍵ローテーション対応としてキャッシュをクリアして1回だけ再取得する。
            if ($kid !== null && ! isset($jwks[$kid])) {
                $jwks = $this->refreshJwks();
            }

            if ($kid === null || ! isset($jwks[$kid])) {
                throw new WillIdTokenException('JWT の kid に対応する公開鍵が見つかりません。');
            }

            $publicKey = InMemory::plainText($jwks[$kid]);

            // C-04: lcobucci/jwt v5.x では InMemory::plainText('') が
            // InvalidKeyProvided 例外をスローする。検証専用のため、
            // 署名に使用しない非空のダミー文字列を指定する。
            $config = Configuration::forAsymmetricSigner(
                new Sha256(),
                InMemory::plainText('unused-signing-key'), // 検証専用 — 署名には使用しない
                $publicKey
            );

            // M-01: config 値を使用する（ハードコードを排除）
            $clockSkew = config('willid.clock_skew', 30);

            $config->setValidationConstraints(
                new IssuedBy(config('willid.issuer')),
                new PermittedFor(config('willid.client_id')),
                new SignedWith(new Sha256(), $publicKey),
                new StrictValidAt(
                    SystemClock::fromUTC(),
                    new \DateInterval('PT' . $clockSkew . 'S')
                ),
            );

            $jwt = $config->parser()->parse($token);
            assert($jwt instanceof Plain);

            $config->validator()->assert($jwt, ...$config->validationConstraints());

            return $jwt;

        } catch (WillIdTokenException $e) {
            throw $e;
        } catch (\Throwable $e) {
            Log::debug('Will ID JWT 検証失敗', ['error' => $e->getMessage()]);
            throw new WillIdTokenException('Will ID トークンが無効です。', previous: $e);
        }
    }

    /**
     * Will ID JWKS からの公開鍵をキャッシュ付きで取得する。
     *
     * M-07: stale-while-revalidate パターンを採用。
     * JWKS 取得に失敗した場合、既存キャッシュ（stale）があればそれを延長して返す。
     * 障害検知のために Log::warning() でエラーを記録する。
     *
     * @return array<string, string>  kid => PEM 形式公開鍵 のマップ
     */
    public function getJwks(): array
    {
        $cacheKey = 'willid_jwks';
        $staleCacheKey = 'willid_jwks_stale';
        $ttl = config('willid.jwks_cache_ttl', 3600);

        return Cache::remember($cacheKey, $ttl, function () use ($staleCacheKey) {
            try {
                $response = Http::timeout(5)->get(config('willid.jwks_uri'));
                $response->throw();

                $keys = [];
                foreach ($response->json('keys', []) as $jwk) {
                    $rsa = \phpseclib3\Crypt\RSA::loadPublicKey([
                        'n' => $jwk['n'],
                        'e' => $jwk['e'],
                    ]);
                    $keys[$jwk['kid']] = $rsa->toString('PKCS8');
                }

                // 正常取得できた場合、stale キャッシュも更新（TTL を長めに設定）
                Cache::put($staleCacheKey, $keys, 86400);

                return $keys;
            } catch (\Throwable $e) {
                Log::warning('Will ID JWKS 取得失敗。stale キャッシュへフォールバックを試みます。', [
                    'error' => $e->getMessage(),
                ]);

                // stale キャッシュがあれば返す（例外をスローしない）
                $stale = Cache::get($staleCacheKey);
                if ($stale !== null) {
                    return $stale;
                }

                // stale もなければ例外をスロー
                throw $e;
            }
        });
    }

    /**
     * JWKS キャッシュをクリアして再取得する（鍵ローテーション対応）。
     * リトライは 1 回のみ。
     *
     * @return array<string, string>
     */
    public function refreshJwks(): array
    {
        Cache::forget('willid_jwks');
        return $this->getJwks();
    }
}
```

### 例外クラス

ファイル: `app/Exceptions/WillIdTokenException.php`

```php
<?php

namespace App\Exceptions;

use Symfony\Component\HttpKernel\Exception\HttpException;

class WillIdTokenException extends HttpException
{
    public function __construct(
        string $message = 'Will ID トークンが無効です。',
        ?\Throwable $previous = null,
    ) {
        parent::__construct(401, $message, $previous);
    }
}
```

### サービスプロバイダへの登録

`WillIdService` はコンストラクタ引数を持たないため、Laravel のコンテナが自動解決する。
明示的なバインドは不要だが、テスト時のモック容易性のためにインターフェースを設けてもよい。

```php
// コントローラーでの利用例
public function __construct(
    private readonly WillIdService $willIdService,
) {}
```

> **L-06 補足**: JWT の `alg` ヘッダー検証について — lcobucci/jwt の `SignedWith` 制約が内部的に `alg` ヘッダーの一致を検証するため、アルゴリズム混同攻撃（`alg: none` 等）は `WillIdService` の現在の実装で防御されている。この防御はライブラリの挙動に依存しているが、`Sha256` signer を明示的に指定しているため十分安全である。

---

## 3. HybridAuth ミドルウェアの設計

### 役割

`auth:sanctum` ミドルウェアの代替として使用する。
`Authorization` ヘッダーを検査し、JWT であれば Will ID 検証、それ以外は Sanctum へフォールバックする。

> **C-02 補足**: Sanctum 分岐は **API トークン認証のみ** を前提としている。SPA 認証（Cookie ベース）は対象外であり、`EnsureFrontendRequestsAreStateful` ミドルウェアのリクエスト前処理はバイパスされる。SPA 認証が必要な場合は、Sanctum のステートフルミドルウェアを別途パイプラインに組み込む必要がある。

### 処理フロー

```
リクエスト受信
    │
    ▼
Authorization ヘッダーが存在する？
    │ No → 401 Unauthorized
    │ Yes
    ▼
"Bearer " プレフィックスを除いたトークンを取得
    │
    ▼
JWT 形式か判定（"." が 2 つ含まれているか）
    │
    ├─ Yes（JWT）
    │       │
    │       ▼
    │   WillIdService::verifyToken() を呼び出し
    │   （JWKS 取得 → 署名・クレーム検証 → sub/email_verified 検証）
    │       │
    │       ├─ 検証失敗 → 401 Unauthorized
    │       │
    │       └─ 検証成功
    │               │
    │               ▼
    │           sub クレームで users テーブルを検索
    │               │
    │               ├─ ユーザー未存在 → 401 Unauthorized
    │               │  （登録は /auth/willid/callback で行う）
    │               │
    │               └─ ユーザー存在 → Auth::setUser() でセット → 次のミドルウェアへ
    │
    └─ No（Sanctum トークン）
            │
            ▼
        Sanctum の標準検証に委譲（API トークン認証のみ対応）
            │
            ├─ 検証失敗 → 401 Unauthorized
            └─ 検証成功 → 次のミドルウェアへ
```

### JWKS 検証の仕組み

Will ID サーバーは OpenID Connect の標準仕様に従い、公開鍵を JWKS（JSON Web Key Set）形式で公開する。
`WillIdService` は以下の手順で JWT を検証する。

1. `config('willid.jwks_uri')` の URL から公開鍵セットを取得
2. JWT ヘッダーの `kid`（Key ID）に一致する鍵を選択
3. `kid` がキャッシュにない場合、鍵ローテーション対応としてキャッシュクリア＆1回再取得（M-02）
4. RSA 公開鍵で署名を検証
5. `iss`（発行者）・`aud`（対象クライアント）・`exp`（有効期限、クロックスキュー考慮）を検証

JWKS レスポンスは `cache()->remember()` で TTL `config('willid.jwks_cache_ttl')` 秒間キャッシュし、毎リクエストの HTTP 呼び出しを回避する。JWKS 取得失敗時は stale キャッシュへのフォールバックを行う（M-07）。

### ミドルウェア実装コード

ファイル: `app/Http/Middleware/HybridAuth.php`

```php
<?php

namespace App\Http\Middleware;

use App\Exceptions\WillIdTokenException;
use App\Models\User;
use App\Services\WillIdService;
use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Log;
use Symfony\Component\HttpFoundation\Response;

class HybridAuth
{
    public function __construct(
        private readonly WillIdService $willIdService,
    ) {}

    /**
     * JWT かどうかを判定する（"." が 2 つ含まれている）。
     */
    private function isJwt(string $token): bool
    {
        return substr_count($token, '.') === 2;
    }

    /**
     * Will ID JWT を検証し、成功した場合はユーザーを返す。
     */
    private function authenticateViaWillId(string $token): ?User
    {
        try {
            $claims = $this->willIdService->verifyToken($token);

            $sub = $claims['sub'];

            return User::where('will_id_sub', $sub)->first();

        } catch (WillIdTokenException $e) {
            // N-06: JWT 認証失敗をログに記録する。不正アクセスの検知・デバッグに必要。
            Log::info('Will ID JWT 認証失敗', ['message' => $e->getMessage()]);
            return null;
        }
    }

    public function handle(Request $request, Closure $next): Response
    {
        $bearerToken = $request->bearerToken();

        if (! $bearerToken) {
            return response()->json(['message' => __('認証情報がありません。')], 401);
        }

        if ($this->isJwt($bearerToken)) {
            // Will ID JWT 検証パス
            $user = $this->authenticateViaWillId($bearerToken);

            if (! $user) {
                return response()->json(['message' => __('Will IDトークンが無効です。')], 401);
            }

            // M-04: API ステートレス認証のため Auth::setUser() を使用する。
            // Auth::login() はセッション書き込みを試みるため不適切。
            Auth::setUser($user);
            $request->setUserResolver(fn () => $user);

        } else {
            // Sanctum トークン検証パス（API トークン認証のみ対応 — C-02）
            $guard = Auth::guard('sanctum');
            $user = $guard->user();

            if (! $user) {
                return response()->json(['message' => __('認証情報が無効です。')], 401);
            }
        }

        return $next($request);
    }
}
```

> **注意**: JWT 検証ライブラリとして `lcobucci/jwt` を使用する。
> `phpseclib3` は JWKS の RSA 鍵変換に使用する。
> 両パッケージは Composer でインストールする必要がある。

```bash
composer require lcobucci/jwt phpseclib/phpseclib
```

> **L-03 補足**: エラーメッセージは Laravel の `__()` ヘルパーで囲んでおり、将来的な国際化対応に備えている。日本語圏のみが対象の間は `lang/ja.json` を用意する必要はなく、ヘルパーはそのまま原文を返す。

### bootstrap/app.php への登録

```php
->withMiddleware(function (Middleware $middleware) {
    $middleware->alias([
        'auth'           => \App\Http\Middleware\Authenticate::class,
        'admin'          => \App\Http\Middleware\EnsureUserIsAdmin::class,
        'internal.token' => \App\Http\Middleware\InternalApiToken::class,
        'hybrid.auth'    => \App\Http\Middleware\HybridAuth::class,  // ← 追加
    ]);
})
```

### routes/api.php での使用例

既存の `auth:sanctum` を `hybrid.auth` に置き換えることで移行する。
移行期間中は両者を共存させても構わない（別エンドポイントに適用する場合）。

```php
// 移行前
Route::middleware(['auth:sanctum', 'verified'])->group(function () {
    Route::apiResource('decks', DeckController::class);
});

// 移行後（Will ID + Sanctum 両対応）
Route::middleware(['hybrid.auth', 'verified'])->group(function () {
    Route::apiResource('decks', DeckController::class);
});
```

---

## 4. Will ID 関連の新規 API エンドポイント設計

### エンドポイント一覧

| メソッド | パス | 認証 | レート制限 | 概要 |
|---|---|---|---|---|
| POST | `/api/auth/willid/callback` | 不要 | `throttle:30,1` | Will ID ログイン（ユーザー作成 or 紐付け → Sanctum トークン発行） |
| POST | `/api/auth/willid/link` | `hybrid.auth` + `verified` | — | 既存ユーザーに Will ID を紐付ける |
| DELETE | `/api/auth/willid/link` | `hybrid.auth` + `verified` | — | Will ID 連携を解除する（M-09） |
| GET | `/api/auth/willid/status` | `hybrid.auth` + `verified` | — | Will ID 連携状態を確認する |

---

### POST `/api/auth/willid/callback`

**概要**: Will ID でサインインしたクライアントがこのエンドポイントへ JWT を送信する。
バックエンドはトークンを検証し、ユーザーを作成または既存ユーザーと紐付けて Sanctum トークンを返す。

**認証**: 不要（JWT 自体をリクエストボディで受け取る）

**レート制限**: `throttle:30,1`（M-03 — 認証不要エンドポイントの DoS 対策）

#### リクエスト

```http
POST /api/auth/willid/callback
Content-Type: application/json

{
  "will_id_token": "eyJhbGciOiJSUzI1NiIsImtpZCI6Ii..."
}
```

| フィールド | 型 | 必須 | 説明 |
|---|---|---|---|
| `will_id_token` | string | ○ | Will ID が発行した ID Token（JWT） |

#### 処理フロー

```
JWT 検証（WillIdService::verifyToken()）
    │
    ├─ 失敗 → 401
    │
    └─ 成功（sub, email, email_verified, name を取得）
            │
            ▼
        sub が空/null → 401（M-08）
            │
            ▼
        sub クレームで users テーブルを検索
            │
            ├─ ユーザー存在 → Sanctum トークン発行 → 200
            │
            └─ ユーザー未存在
                    │
                    ▼
                email_verified == true ?（C-05）
                    │
                    ├─ No → メール紐付けをスキップ → 新規作成へ
                    │
                    └─ Yes
                        │
                        ▼
                    DB::transaction で email 検索 → 紐付け
                    （unique 制約エラー時は 409）
                        │
                        ├─ メール一致ユーザー存在 → will_id_sub を更新 → Sanctum トークン発行 → 200
                        │
                        └─ メール一致ユーザーも未存在
                                │
                                ▼
                            新規ユーザーを作成
                            （email が null の場合、email カラムは null）
                            will_id_sub を設定
                            Sanctum トークン発行 → 201
```

#### レスポンス（成功）

```json
// 200 OK（既存ユーザー）または 201 Created（新規ユーザー）
{
  "token": "1|abcdefg...",
  "token_type": "Bearer",
  "user": {
    "id": 42,
    "name": "山田 太郎",
    "email": "taro@example.com",
    "identifier": "abc123xyz789",
    "is_admin": false,
    "email_verified_at": "2026-01-10T12:00:00.000000Z",
    "will_id_linked": true
  }
}
```

> **L-04 補足**: レスポンスの `will_id_linked` は User モデルの Accessor（後述セクション 5）または API Resource で公開する。

#### レスポンス（エラー）

```json
// 401 Unauthorized
{ "message": "Will IDトークンが無効です。" }

// 409 Conflict（レースコンディション — 同一 sub が他ユーザーに紐付けられた場合）
{ "message": "この Will ID はすでに別のアカウントに紐付いています。" }

// 422 Unprocessable Entity
{
  "message": "バリデーションエラーが発生しました。",
  "errors": {
    "will_id_token": ["will_id_tokenは必須です。"]
  }
}
```

#### コントローラースケルトン

```php
// app/Http/Controllers/Auth/WillIdCallbackController.php

use App\Models\User;
use App\Services\WillIdService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class WillIdCallbackController extends Controller
{
    public function __construct(
        private readonly WillIdService $willIdService,
    ) {}

    public function __invoke(Request $request): JsonResponse
    {
        $request->validate([
            'will_id_token' => ['required', 'string'],
        ]);

        $claims = $this->willIdService->verifyToken($request->will_id_token);
        // 失敗時は WillIdTokenException（401）がスローされる

        $sub            = $claims['sub'];
        $email          = $claims['email'] ?? null;
        $emailVerified  = $claims['email_verified'] ?? false;
        $name           = $claims['name'] ?? 'ユーザー';

        // sub で検索
        $user = User::where('will_id_sub', $sub)->first();

        // C-05: email_verified が true の場合のみ、メール一致による自動紐付けを行う。
        // 未検証メールでの紐付けはアカウント乗っ取りリスクがあるため禁止する。
        if (! $user && $email && $emailVerified) {
            // C-05: DB トランザクション + unique 制約でレースコンディションを防止
            try {
                $user = DB::transaction(function () use ($sub, $email) {
                    $existingUser = User::where('email', $email)
                        ->lockForUpdate()
                        ->first();

                    if ($existingUser) {
                        $existingUser->update([
                            'will_id_sub'       => $sub,
                            'will_id_linked_at' => now(),
                        ]);
                    }

                    return $existingUser;
                });
            } catch (\Illuminate\Database\QueryException $e) {
                // will_id_sub の unique 制約違反 → 他リクエストが先に紐付けた
                if (str_contains($e->getMessage(), 'Duplicate entry') ||
                    str_contains($e->getMessage(), 'UNIQUE constraint')) {
                    return response()->json(
                        ['message' => __('この Will ID はすでに別のアカウントに紐付いています。')],
                        409
                    );
                }
                throw $e;
            }
        }

        // 新規作成
        $isNew = false;
        if (! $user) {
            // N-05: 同一 sub のダブルタップ等による競合リクエスト対策。
            // will_id_sub の unique 制約違反時は、先に作成されたユーザーを再取得する。
            try {
                // N-03: password を null に設定する。Will ID 経由ユーザーはパスワード未設定状態で作成し、
                // 連携解除時のログイン手段喪失防止バリデーションで password !== null で判定する。
                // ランダムパスワードを設定する従来方式では「パスワード設定済み」と誤判定されるため廃止。
                $user = User::create([
                    'name'              => $name,
                    // M-06: email が null の場合はそのまま null を保存する。
                    // @willid.local のような配信不可アドレスは使用しない。
                    'email'             => $email,
                    'password'          => null,
                    'identifier'        => User::generateUniqueIdentifier(),
                    'will_id_sub'       => $sub,
                    'will_id_linked_at' => now(),
                    // Will ID 側で email_verified が true の場合のみメール認証済みとみなす
                    'email_verified_at' => $emailVerified ? now() : null,
                ]);
                $isNew = true;
            } catch (\Illuminate\Database\QueryException $e) {
                if (str_contains($e->getMessage(), 'Duplicate entry') ||
                    str_contains($e->getMessage(), 'UNIQUE constraint')) {
                    // 競合リクエストが先に作成した — 作成済みユーザーを取得
                    $user = User::where('will_id_sub', $sub)->first();
                    if (! $user) {
                        throw $e; // 想定外の状態
                    }
                } else {
                    throw $e;
                }
            }
        }

        // L-07: X-Device-Id のサニタイズ（最大 255 文字に制限）
        $deviceId = $request->header('X-Device-Id');
        $deviceId = $deviceId !== null ? Str::limit($deviceId, 255, '') : Str::uuid()->toString();
        $deviceName = 'willid:' . $deviceId;

        $token = $user->createToken($deviceName)->plainTextToken;

        return response()->json([
            'token'      => $token,
            'token_type' => 'Bearer',
            'user'       => $user->toApiResponse(),
        ], $isNew ? 201 : 200);
    }
}
```

> **M-05 補足**: `generateUniqueIdentifier()` は `User` モデルの static メソッドとして定義する（セクション 5 参照）。`formatUser()` は `User::toApiResponse()` に改名し、モデルのインスタンスメソッドとして実装する。既存コードベースに対応するメソッドがある場合はそちらを使用する。

---

### POST `/api/auth/willid/link`

**概要**: Sanctum または Will ID で認証済みのユーザーが、自分のアカウントに Will ID を紐付ける。
すでに別のアカウントに紐付いている `sub` は拒否する。

**認証**: `hybrid.auth` + `verified`

#### リクエスト

```http
POST /api/auth/willid/link
Authorization: Bearer <sanctum_token または will_id_jwt>
Content-Type: application/json

{
  "will_id_token": "eyJhbGciOiJSUzI1NiIsImtpZCI6Ii..."
}
```

#### レスポンス（成功）

```json
// 200 OK
{
  "message": "Will IDの連携が完了しました。",
  "will_id_linked_at": "2026-04-04T10:30:00.000000Z"
}
```

#### レスポンス（エラー）

```json
// 409 Conflict（他ユーザーに紐付き済み）
{ "message": "このWill IDはすでに別のアカウントに紐付いています。" }

// 422 Unprocessable Entity
{ "message": "バリデーションエラーが発生しました。", "errors": { ... } }
```

#### コントローラースケルトン

```php
// app/Http/Controllers/Auth/WillIdLinkController.php

use App\Services\WillIdService;

class WillIdLinkController extends Controller
{
    public function __construct(
        private readonly WillIdService $willIdService,
    ) {}

    public function __invoke(Request $request): JsonResponse
    {
        $request->validate([
            'will_id_token' => ['required', 'string'],
        ]);

        $claims = $this->willIdService->verifyToken($request->will_id_token);
        $sub    = $claims['sub'];

        // 他ユーザーへの紐付き確認
        $existing = User::where('will_id_sub', $sub)
                        ->where('id', '!=', $request->user()->id)
                        ->exists();

        if ($existing) {
            return response()->json(
                ['message' => __('このWill IDはすでに別のアカウントに紐付いています。')],
                409
            );
        }

        // N-02: exists() チェックと update() の間の TOCTOU レースコンディション対策。
        // DB の unique 制約が最終防衛ラインとなるため、QueryException を catch して
        // ユーザーに 500 ではなく 409 を返す。
        try {
            $request->user()->update([
                'will_id_sub'       => $sub,
                'will_id_linked_at' => now(),
            ]);
        } catch (\Illuminate\Database\QueryException $e) {
            if (str_contains($e->getMessage(), 'Duplicate entry') ||
                str_contains($e->getMessage(), 'UNIQUE constraint')) {
                return response()->json(
                    ['message' => __('このWill IDはすでに別のアカウントに紐付いています。')],
                    409
                );
            }
            throw $e;
        }

        return response()->json([
            'message'           => __('Will IDの連携が完了しました。'),
            'will_id_linked_at' => $request->user()->fresh()->will_id_linked_at,
        ]);
    }
}
```

---

### DELETE `/api/auth/willid/link`（M-09）

**概要**: 認証済みユーザーが Will ID 連携を解除する。
ログイン手段喪失を防ぐため、Sanctum トークンが少なくとも 1 つ存在するか、パスワードが設定されていることを確認する。

**認証**: `hybrid.auth` + `verified`

#### レスポンス（成功）

```json
// 200 OK
{ "message": "Will IDの連携を解除しました。" }
```

#### レスポンス（エラー）

```json
// 409 Conflict（ログイン手段喪失リスク）
{ "message": "他のログイン方法が設定されていないため、連携を解除できません。" }
```

#### コントローラースケルトン

```php
// app/Http/Controllers/Auth/WillIdUnlinkController.php

class WillIdUnlinkController extends Controller
{
    public function __invoke(Request $request): JsonResponse
    {
        $user = $request->user();

        if (! $user->isWillIdLinked()) {
            return response()->json(
                ['message' => __('Will IDは連携されていません。')],
                422
            );
        }

        // N-03: ログイン手段喪失防止。
        // Will ID 経由の新規ユーザーは password = null で作成されるため、
        // password !== null だけでパスワード設定済みかを正確に判定できる。
        // is_passwordless フラグは不要（password カラムの nullable 化で解決）。
        $hasPassword = $user->password !== null;
        $hasTokens   = $user->tokens()->count() > 1; // 現在のリクエストのトークンを除く

        if (! $hasPassword && ! $hasTokens) {
            return response()->json(
                ['message' => __('他のログイン方法が設定されていないため、連携を解除できません。')],
                409
            );
        }

        $user->unlinkWillId();

        return response()->json([
            'message' => __('Will IDの連携を解除しました。'),
        ]);
    }
}
```

---

### GET `/api/auth/willid/status`

**概要**: 認証済みユーザーの Will ID 連携状態を返す。

**認証**: `hybrid.auth` + `verified`

#### リクエスト

```http
GET /api/auth/willid/status
Authorization: Bearer <sanctum_token または will_id_jwt>
```

#### レスポンス

```json
// 200 OK
{
  "will_id_linked": true,
  "will_id_linked_at": "2026-04-04T10:30:00.000000Z"
}
```

```json
// 200 OK（未連携）
{
  "will_id_linked": false,
  "will_id_linked_at": null
}
```

#### コントローラースケルトン（N-04）

```php
// app/Http/Controllers/Auth/WillIdStatusController.php

use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class WillIdStatusController extends Controller
{
    public function __invoke(Request $request): JsonResponse
    {
        $user = $request->user();

        return response()->json([
            'will_id_linked'    => $user->isWillIdLinked(),
            'will_id_linked_at' => $user->will_id_linked_at,
        ]);
    }
}
```

### routes/api.php への追加

```php
// Will ID 認証エンドポイント（認証不要 / M-03: レート制限あり）
Route::prefix('auth/willid')->group(function () {
    Route::post('callback', WillIdCallbackController::class)
         ->middleware('throttle:30,1');
});

// Will ID 管理エンドポイント（認証必須）
Route::prefix('auth/willid')
     ->middleware(['hybrid.auth', 'verified'])
     ->group(function () {
         Route::post('link',    WillIdLinkController::class);
         Route::delete('link',  WillIdUnlinkController::class);  // M-09
         Route::get('status',   WillIdStatusController::class);
     });
```

---

## 5. User モデルの変更

### fillable・casts の追加

```php
// app/Models/User.php

protected $fillable = [
    'name',
    'email',
    'password',
    'identifier',
    'will_id_sub',       // ← 追加
    'will_id_linked_at', // ← 追加
];

protected function casts(): array
{
    return [
        'email_verified_at'  => 'datetime',
        'password'           => 'hashed',
        'is_admin'           => 'boolean',
        'will_id_linked_at'  => 'datetime', // ← 追加
    ];
}
```

### email・password カラムの nullable 対応（M-06 / N-03）

Will ID 経由の新規ユーザーは email クレームが存在しない可能性がある。
`@willid.local` のような配信不可アドレスを設定する代わりに、email カラムを nullable にする。

また、Will ID 経由の新規ユーザーは `password` を `null` で作成する（N-03）。
これにより `is_passwordless` フラグを別途導入する必要がなくなり、連携解除時の
ログイン手段喪失防止バリデーションで `password !== null` のみで正確に判定できる。

```php
// マイグレーション（既に nullable でない場合のみ必要）
Schema::table('users', function (Blueprint $table) {
    $table->string('email')->nullable()->change();
    // N-03: Will ID 経由ユーザーはパスワード未設定で作成するため nullable 化
    $table->string('password')->nullable()->change();
});
```

> **注意**: 既存の email / password の unique 制約がある場合、null 値は制約に違反しない（MySQL / PostgreSQL ともに NULL は unique 制約の対象外）。既存ユーザーの password カラムにはハッシュ値が格納されているため影響なし。

### Will ID 関連ヘルパーメソッド

```php
// app/Models/User.php に追加するメソッド群

/**
 * Will ID が連携されているかどうかを返す。
 */
public function isWillIdLinked(): bool
{
    return $this->will_id_sub !== null;
}

/**
 * L-04: API レスポンス用の Accessor。
 * $appends に追加するか、API Resource で使用する。
 */
protected function willIdLinked(): \Illuminate\Database\Eloquent\Casts\Attribute
{
    return Attribute::make(
        get: fn () => $this->isWillIdLinked(),
    );
}

// $appends に追加（API Resource を使用しない場合）
protected $appends = ['will_id_linked'];

/**
 * Will ID を連携する。
 *
 * @param  string  $sub  Will ID の sub クレーム
 */
public function linkWillId(string $sub): void
{
    $this->update([
        'will_id_sub'       => $sub,
        'will_id_linked_at' => now(),
    ]);
}

/**
 * Will ID の連携を解除する。
 */
public function unlinkWillId(): void
{
    $this->update([
        'will_id_sub'       => null,
        'will_id_linked_at' => null,
    ]);
}

/**
 * M-05 / N-07: 一意な identifier を生成する。
 * 既存のユーザー作成フローと同じロジックを使用する。
 * exists() チェックと create() の間の TOCTOU 対策として、
 * 呼び出し元で DB unique 制約違反時にリトライすることを推奨する。
 * Str::random(12) は十分なエントロピーを持つため衝突確率は極めて低い。
 */
public static function generateUniqueIdentifier(): string
{
    $maxAttempts = 3;
    for ($i = 0; $i < $maxAttempts; $i++) {
        $identifier = \Illuminate\Support\Str::random(12);
        if (! self::where('identifier', $identifier)->exists()) {
            return $identifier;
        }
    }

    // 万が一 3 回とも衝突した場合（実運用では発生しない想定）
    throw new \RuntimeException('identifier の生成に失敗しました。');
}

/**
 * M-05: API レスポンス用のフォーマット。
 * 既存の API Resource がある場合はそちらを優先する。
 */
public function toApiResponse(): array
{
    return [
        'id'                => $this->id,
        'name'              => $this->name,
        'email'             => $this->email,
        'identifier'        => $this->identifier,
        'is_admin'          => $this->is_admin,
        'email_verified_at' => $this->email_verified_at,
        'will_id_linked'    => $this->isWillIdLinked(),
    ];
}
```

---

## 6. 設定ファイル（config/willid.php）

```php
<?php

// config/willid.php

return [

    /*
    |--------------------------------------------------------------------------
    | Will ID サーバー設定
    |--------------------------------------------------------------------------
    */

    // Will ID 認可サーバーのベース URL
    'issuer' => env('WILLID_ISSUER', 'https://auth.willid.example.com'),

    // JWKS（公開鍵セット）エンドポイント
    'jwks_uri' => env('WILLID_JWKS_URI', 'https://auth.willid.example.com/.well-known/jwks.json'),

    // OpenID Connect Discovery エンドポイント（参照用）
    'discovery_uri' => env('WILLID_DISCOVERY_URI', 'https://auth.willid.example.com/.well-known/openid-configuration'),

    /*
    |--------------------------------------------------------------------------
    | クライアント設定
    |--------------------------------------------------------------------------
    */

    // TCG Verse に発行されたクライアント ID（JWT の aud クレームと照合する）
    'client_id' => env('WILLID_CLIENT_ID', ''),

    // クライアントシークレット（サーバーサイドフロー使用時のみ）
    'client_secret' => env('WILLID_CLIENT_SECRET', ''),

    /*
    |--------------------------------------------------------------------------
    | トークン検証パラメータ
    |--------------------------------------------------------------------------
    */

    // JWKS キャッシュ TTL（秒）。鍵ローテーションに備えて 1 時間程度が妥当
    'jwks_cache_ttl' => (int) env('WILLID_JWKS_CACHE_TTL', 3600),

    // 許容するクロックスキュー（秒）。exp/nbf 検証時のズレを吸収する
    'clock_skew' => (int) env('WILLID_CLOCK_SKEW', 30),

    // N-01: アルゴリズムは RS256 固定。WillIdService 内で new Sha256() をハードコードしている。
    // 将来的にアルゴリズムを動的に選択する必要が生じた場合は、ここに config を追加し
    // WillIdService 内で Signer ファクトリを実装する。

];
```

### .env への追加項目

```dotenv
WILLID_ISSUER=https://auth.willid.example.com
WILLID_JWKS_URI=https://auth.willid.example.com/.well-known/jwks.json
WILLID_CLIENT_ID=tcg_verse_prod
WILLID_CLIENT_SECRET=
WILLID_JWKS_CACHE_TTL=3600
WILLID_CLOCK_SKEW=30
```

---

## 7. 並行運用期間の設計

### 移行フェーズ

```
Phase 1（現在）: Sanctum 認証のみ
Phase 2（実装後）: Sanctum + Will ID 並行サポート
Phase 3（移行完了後）: Will ID メイン（Sanctum は互換性のため残存）
Phase 4（最終）: Sanctum 完全廃止（任意）
```

### Phase 2 の変更点まとめ

| 変更対象 | 変更内容 | 既存機能への影響 |
|---|---|---|
| DB | `will_id_sub`, `will_id_linked_at` カラム追加（nullable） | なし |
| DB | `email` カラムを nullable に変更（M-06） | なし（既存ユーザーは email 設定済み） |
| DB | `password` カラムを nullable に変更（N-03） | なし（既存ユーザーは password 設定済み） |
| `bootstrap/app.php` | `hybrid.auth` ミドルウェアを登録 | なし |
| `routes/api.php` | Will ID 専用エンドポイント 4 本追加（callback / link / unlink / status） | なし |
| `routes/api.php` | `auth:sanctum` を `hybrid.auth` に置き換え | 既存 Sanctum トークンは引き続き動作 |
| `User` モデル | `will_id_sub`, `will_id_linked_at` を fillable/casts に追加 | なし |
| `WillIdService` | JWT 検証ロジックを集約した新規サービスクラス | なし |
| `config/willid.php` | 新規ファイル追加 | なし |

### 既存エンドポイントの移行方法

**移行前後で Sanctum トークンは引き続き動作する**。クライアント側の変更は不要。

```php
// 移行前（Sanctum 専用）
Route::middleware(['auth:sanctum', 'verified'])->group(function () {
    Route::apiResource('users', UserController::class)->except(['store']);
    Route::apiResource('decks', DeckController::class);
    Route::put('decks/order', [DeckController::class, 'updateOrder']);
    Route::delete('account', [UserController::class, 'deleteAccount']);
    Route::prefix('events')->group(function () {
        Route::get('pins',           [EventPinController::class, 'index']);
        Route::post('{event}/pin',   [EventPinController::class, 'store']);
        Route::delete('{event}/pin', [EventPinController::class, 'destroy']);
    });
});

// 移行後（Sanctum + Will ID 両対応）
Route::middleware(['hybrid.auth', 'verified'])->group(function () {
    // 以下は変更なし。auth:sanctum → hybrid.auth に変えるだけ。
    Route::apiResource('users', UserController::class)->except(['store']);
    Route::apiResource('decks', DeckController::class);
    Route::put('decks/order', [DeckController::class, 'updateOrder']);
    Route::delete('account', [UserController::class, 'deleteAccount']);
    Route::prefix('events')->group(function () {
        Route::get('pins',           [EventPinController::class, 'index']);
        Route::post('{event}/pin',   [EventPinController::class, 'store']);
        Route::delete('{event}/pin', [EventPinController::class, 'destroy']);
    });
});
```

### Phase 4: Sanctum 完全廃止の手順（将来）

1. 全ユーザーの `will_id_sub` が埋まっていることを確認
2. `POST /login`, `POST /register` エンドポイントを廃止（または 410 Gone に変更）
3. `HybridAuth` ミドルウェアの Sanctum フォールバック分岐を削除
4. `personal_access_tokens` テーブルを削除（マイグレーション）
5. `composer remove laravel/sanctum`

---

## 8. テスト方針

### 必要な Composer パッケージ

```bash
# phpseclib は JWKS の RSA 鍵変換に使用（本体と共通）
# lcobucci/jwt は本体依存としてインストール済み — テストでもそのまま使用する
# L-01: firebase/php-jwt は不要（lcobucci/jwt を使用するため）
```

テスト内では `lcobucci/jwt` を使って署名済みの偽 JWT を生成する。

### ユニットテスト

ファイル: `tests/Unit/Middleware/HybridAuthTest.php`

| テストケース | 検証内容 |
|---|---|
| `test_jwt_with_valid_will_id_token_authenticates_user` | 正常な Will ID JWT → ユーザーが認証される |
| `test_jwt_with_expired_token_returns_401` | 有効期限切れ JWT → 401 |
| `test_jwt_with_invalid_signature_returns_401` | 署名が不正な JWT → 401 |
| `test_jwt_with_wrong_issuer_returns_401` | iss クレームが不一致 → 401 |
| `test_jwt_with_wrong_audience_returns_401` | aud クレームが不一致 → 401 |
| `test_jwt_with_unknown_sub_returns_401` | 未登録の sub → 401 |
| `test_jwt_with_null_sub_returns_401` | sub クレームが null の JWT → 401（M-08） |
| `test_sanctum_token_falls_through_to_sanctum_guard` | Sanctum トークン → Sanctum で認証される |
| `test_missing_authorization_header_returns_401` | ヘッダーなし → 401 |
| `test_jwks_is_cached` | JWKS が 2 回目以降はキャッシュから取得される |
| `test_jwks_cache_refresh_on_unknown_kid` | 未知の kid 時にキャッシュ再取得が行われる（M-02） |
| `test_jwks_fetch_failure_uses_cached_keys` | JWKS 取得失敗時にキャッシュ済みの鍵が使用される（M-07） |

#### テストスケルトン

```php
<?php

namespace Tests\Unit\Middleware;

use App\Http\Middleware\HybridAuth;
use App\Models\User;
use App\Services\WillIdService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class HybridAuthTest extends TestCase
{
    use RefreshDatabase;

    /**
     * lcobucci/jwt を使って RS256 JWT を生成するヘルパー。
     * テスト用 RSA 鍵ペアはフィクスチャから読み込む。
     */
    private function makeSignedJwt(
        string $sub,
        string $email = 'test@example.com',
        bool $emailVerified = true,
        int $expiresIn = 3600,
        bool $wrongIssuer = false,
        bool $wrongAudience = false,
        ?string $kid = null,
    ): string {
        // lcobucci/jwt の Configuration::forAsymmetricSigner() を使用して
        // テスト用 RSA 秘密鍵で署名された JWT を生成する。
        // kid はヘッダーに含める。
        // ...（実装省略）
    }

    public function test_jwt_with_valid_will_id_token_authenticates_user(): void
    {
        $user = User::factory()->create(['will_id_sub' => 'willid|test-sub-001']);

        Http::fake([
            config('willid.jwks_uri') => Http::response($this->fakeJwksResponse()),
        ]);

        $token = $this->makeSignedJwt('willid|test-sub-001');

        $request = Request::create('/api/decks', 'GET');
        $request->headers->set('Authorization', "Bearer {$token}");

        $middleware = app(HybridAuth::class);
        $response = $middleware->handle($request, fn ($req) => response()->json(['ok' => true]));

        $this->assertEquals(200, $response->getStatusCode());
    }

    public function test_jwt_with_expired_token_returns_401(): void
    {
        Http::fake([config('willid.jwks_uri') => Http::response($this->fakeJwksResponse())]);

        $token = $this->makeSignedJwt('willid|test-sub-001', expiresIn: -3600);

        $request = Request::create('/api/decks', 'GET');
        $request->headers->set('Authorization', "Bearer {$token}");

        $middleware = app(HybridAuth::class);
        $response = $middleware->handle($request, fn ($req) => response()->json(['ok' => true]));

        $this->assertEquals(401, $response->getStatusCode());
    }

    public function test_jwt_with_null_sub_returns_401(): void
    {
        Http::fake([config('willid.jwks_uri') => Http::response($this->fakeJwksResponse())]);

        // sub を null にした JWT を生成
        $token = $this->makeSignedJwt(sub: '', email: 'test@example.com');

        $request = Request::create('/api/decks', 'GET');
        $request->headers->set('Authorization', "Bearer {$token}");

        $middleware = app(HybridAuth::class);
        $response = $middleware->handle($request, fn ($req) => response()->json(['ok' => true]));

        $this->assertEquals(401, $response->getStatusCode());
    }
}
```

### 結合テスト

ファイル: `tests/Feature/WillIdAuthTest.php`

| テストケース | 検証内容 |
|---|---|
| `test_callback_creates_new_user_and_returns_sanctum_token` | 未登録ユーザーの JWT → 新規ユーザー作成 + Sanctum トークン返却 (201) |
| `test_callback_links_existing_user_by_email` | email 一致 + email_verified:true の既存ユーザー → will_id_sub 紐付け + Sanctum トークン (200) |
| `test_callback_rejects_unverified_email_linking` | email_verified:false の JWT でメール一致紐付けが行われない（C-05） |
| `test_callback_handles_concurrent_email_requests` | 同一メールアドレスへの並列リクエストで不整合が発生しない（C-05） |
| `test_callback_returns_existing_will_id_user` | sub 一致の既存ユーザー → Sanctum トークン返却 (200) |
| `test_callback_rejects_invalid_jwt` | 不正 JWT → 401 |
| `test_callback_rate_limited` | レート制限超過時に 429 が返される（M-03） |
| `test_link_adds_will_id_to_sanctum_user` | Sanctum ユーザーが POST /link → will_id_sub が保存される |
| `test_link_rejects_already_linked_sub` | 別ユーザーに紐付き済みの sub → 409 |
| `test_unlink_removes_will_id` | Will ID 連携解除 → will_id_sub が null（M-09） |
| `test_unlink_rejects_when_no_alternative_login` | 他ログイン手段なしで解除 → 409（M-09） |
| `test_status_returns_linked_for_will_id_user` | Will ID 連携済みユーザー → `will_id_linked: true` |
| `test_status_returns_unlinked_for_sanctum_only_user` | Sanctum のみのユーザー → `will_id_linked: false` |
| `test_protected_endpoint_accepts_will_id_jwt` | Will ID JWT で `/api/decks` にアクセス → 200 |
| `test_protected_endpoint_accepts_sanctum_token` | Sanctum トークンで `/api/decks` にアクセス → 200（既存動作の維持確認） |
| `test_hybrid_auth_with_verified_middleware` | `hybrid.auth` + `verified` でメール未認証ユーザーが 403 になる |
| `test_makeSignedJwt_helper_produces_valid_jwt` | テストヘルパー自体の動作検証 |

---

## 付録: 実装チェックリスト

### Phase 2 実装順序（推奨）

```
[ ] 1. composer require lcobucci/jwt phpseclib/phpseclib
[ ] 2. config/willid.php を作成
[ ] 3. .env に WILLID_* 変数を追加
[ ] 4. マイグレーションファイルを作成・実行（will_id カラム追加 + email / password nullable 化）
[ ] 5. User モデルに will_id_sub / will_id_linked_at / Accessor / ヘルパーメソッドを追加
[ ] 6. WillIdTokenException 例外クラスを作成
[ ] 7. WillIdService クラスを作成（JWT 検証ロジックを集約）
[ ] 8. HybridAuth ミドルウェアを作成（WillIdService を DI で利用）
[ ] 9. bootstrap/app.php にミドルウェアエイリアスを登録
[ ] 10. WillIdCallbackController を作成・テスト
[ ] 11. WillIdLinkController を作成・テスト
[ ] 12. WillIdUnlinkController を作成・テスト
[ ] 13. WillIdStatusController を作成・テスト
[ ] 14. routes/api.php にエンドポイントを追加（callback にレート制限を設定）
[ ] 15. 既存の auth:sanctum を hybrid.auth に置き換え
[ ] 16. ユニットテスト・結合テストを実装
[ ] 17. staging 環境で Will ID との結合確認
```

### 未解決事項（実装前に確認が必要）

| 項目 | 内容 |
|---|---|
| Will ID サーバー URL | `WILLID_ISSUER` / `WILLID_JWKS_URI` の正式な値 |
| クライアント ID | TCG Verse に発行される `client_id` |
| JWT クレーム仕様 | `sub` の形式、`email` / `name` / `email_verified` クレームの有無と保証 |
| `email` クレームの必須性 | Will ID が必ず email を返す仕様か。返さない場合の email nullable 対応が必要（M-06 で対応済み） |
| `email_verified_at` の扱い | Will ID 経由の新規ユーザーは `email_verified` クレームに基づいて設定する（C-05 で対応済み） |
| パスワードレスアカウント | ✅ **解決済み（N-03）**: Will ID 経由の新規ユーザーは `password = null` で作成する。`is_passwordless` フラグは不要。連携解除時は `password !== null` で判定する |
| SPA 認証の要否 | 現設計は API トークン認証のみ対応。SPA 認証が必要な場合は Sanctum ステートフル処理の追加が必要（C-02） |
