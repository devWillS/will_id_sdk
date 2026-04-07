# TCG Verse × Will ID 統合設計書 — レビュー（第2回）

**レビュー日**: 2026-04-04
**対象ファイル**: `docs/tcg_verse_willid_integration.md`（rev.1 — 第1回レビュー反映済み）
**レビュアー**: Claude Opus 4.6
**前提資料**: `docs/review_iteration_1.md`、`docs/fix_iteration_1.md`

---

## 総合評価

第1回レビューで指摘した全21件（重大5件・中程度9件・軽微7件）は、すべて設計書に反映されている。特に重大な問題であった C-05（メール自動紐付けによるアカウント乗っ取りリスク）の修正は、`email_verified` クレーム検証・`DB::transaction()` + `lockForUpdate()`・unique 制約違反のハンドリングという三重の防御で堅実に対応されており、品質が大幅に向上した。

新規追加された `WillIdService` クラス（C-03 対応）により JWT 検証ロジックが一箇所に集約され、設計全体の凝集度が高まっている。連携解除エンドポイント（M-09）の追加や stale-while-revalidate パターン（M-07）の導入も適切である。

一方で、修正に伴って新たに生じた問題が数件確認された。いずれも重大度は中程度以下であり、実装着手は可能だが、実装フェーズで対処すべき事項として記録する。

---

## 第1回指摘の修正状況

### 重大な問題（5件）— 全件修正済み ✅

| ID | 指摘内容 | 修正状況 | 評価 |
|---|---|---|---|
| C-01 | JWT ヘッダーの Base64URL デコード不正 | ✅ `WillIdService::parseAndValidate()` で `strtr($headerB64, '-_', '+/')` に修正。RFC 7515 準拠 | 適切 |
| C-02 | Sanctum ガードのミドルウェアバイパス | ✅ API トークン認証のみの前提を設計書・コードコメント・未解決事項に明記 | 適切 |
| C-03 | WillIdService クラス未定義 | ✅ セクション2として新設。メソッドシグネチャ・例外型・DI パターン・補足説明を完備。ミドルウェアとコントローラーの双方が WillIdService を経由する設計に統一 | 優秀 |
| C-04 | lcobucci/jwt v5.x のダミー秘密鍵問題 | ✅ `InMemory::plainText('unused-signing-key')` に変更。検証専用コメント付き | 適切 |
| C-05 | email 自動紐付けによるアカウント乗っ取り | ✅ `email_verified == true` の検証を追加。`DB::transaction()` + `lockForUpdate()` でレースコンディション防止。unique 制約違反時に 409 を返却 | 優秀 |

### 中程度の問題（9件）— 全件修正済み ✅

| ID | 指摘内容 | 修正状況 | 評価 |
|---|---|---|---|
| M-01 | config 値がハードコード | ✅ `clock_skew`・`jwks_cache_ttl` をともに `config()` 経由に変更 | 適切（※ `allowed_algorithms` は未反映 → N-01 参照） |
| M-02 | JWKS 鍵ローテーション未対応 | ✅ `refreshJwks()` メソッドを追加。kid 不一致時に1回だけ再取得 | 適切 |
| M-03 | コールバックのレート制限なし | ✅ `throttle:30,1` を適用。エンドポイント一覧にもレート制限カラムを追加 | 適切 |
| M-04 | `Auth::login()` のセッション依存 | ✅ `Auth::setUser()` に変更。コメントで理由を明記 | 適切 |
| M-05 | `generateUniqueIdentifier()` / `formatUser()` 未定義 | ✅ User モデルに static メソッド・インスタンスメソッドとして定義 | 適切 |
| M-06 | フォールバックメールアドレス不適切 | ✅ `@willid.local` を廃止。email nullable 化マイグレーションを追加 | 適切 |
| M-07 | JWKS 取得失敗時のフォールバックなし | ✅ stale-while-revalidate パターンを導入。`Log::warning()` でエラー記録 | 優秀 |
| M-08 | `sub` が null の JWT で誤認証 | ✅ `WillIdService::verifyToken()` 内で `empty($sub)` チェックを追加 | 適切 |
| M-09 | 連携解除エンドポイントなし | ✅ `DELETE /api/auth/willid/link` + `WillIdUnlinkController` を追加。ログイン手段喪失防止のバリデーション付き | 適切（※ N-03 参照） |

### 軽微な問題（7件）— 全件修正済み ✅

| ID | 指摘内容 | 修正状況 | 評価 |
|---|---|---|---|
| L-01 | テスト Composer パッケージの矛盾 | ✅ `firebase/php-jwt` の記述を削除。lcobucci/jwt を使用する旨を明記 | 適切 |
| L-02 | マイグレーションファイル名の注記 | ✅ `artisan make:migration` で自動生成される旨の注記を追加 | 適切 |
| L-03 | エラーメッセージの国際化 | ✅ 全エラーメッセージを `__()` ヘルパーで囲んだ。補足説明あり | 適切 |
| L-04 | `will_id_linked` Accessor 未定義 | ✅ User モデルに `willIdLinked` Accessor を定義。`$appends` への追加方法も明記 | 適切 |
| L-05 | パスワードレスアカウントの方針 | ✅ 未解決事項に `is_passwordless` フラグの検討を追加。連携解除で考慮 | 適切 |
| L-06 | `alg` ヘッダー検証の説明 | ✅ WillIdService セクションの補足として `SignedWith` 制約の防御を説明 | 適切 |
| L-07 | `X-Device-Id` のサニタイズ | ✅ `Str::limit()` で最大255文字に制限 | 適切 |

---

## 新たに確認された問題

### 中程度の問題

#### N-01: `allowed_algorithms` config が依然としてコード上で未使用

**該当箇所**: `config/willid.php` の `allowed_algorithms` および `WillIdService::parseAndValidate()` 内

**問題**: M-01 の修正で `clock_skew` と `jwks_cache_ttl` は config 経由に変更されたが、`allowed_algorithms` は反映されていない。`WillIdService` 内では依然として `new Sha256()` がハードコードされている。

現時点では RS256 のみをサポートする設計であるため実害はないが、config に定義しながらコードで参照しないのは設計の不整合である。

**推奨対応**:

- **案A**: `allowed_algorithms` を config から削除し、RS256 固定である旨をコメントで明記する（シンプルで推奨）
- **案B**: config の値に基づいて Signer を動的に選択するファクトリを実装する（将来のアルゴリズム追加に備える場合）

---

#### N-02: `WillIdLinkController` に TOCTOU レースコンディション

**該当箇所**: `WillIdLinkController::__invoke()` の他ユーザー紐付き確認処理

```php
// 他ユーザーへの紐付き確認
$existing = User::where('will_id_sub', $sub)
                ->where('id', '!=', $request->user()->id)
                ->exists();

if ($existing) {
    return response()->json([...], 409);
}

$request->user()->update([
    'will_id_sub'       => $sub,
    'will_id_linked_at' => now(),
]);
```

**問題**: `exists()` チェックと `update()` の間にタイムウィンドウがあり、同時に2つのアカウントが同じ `will_id_sub` を紐付けようとした場合、チェックをすり抜ける可能性がある。`will_id_sub` の unique 制約が DB レベルで防御するが、`QueryException` の catch がないため、ユーザーには 500 エラーが返される。

**推奨対応**: `WillIdCallbackController` と同様に `QueryException` を catch し、unique 制約違反時に 409 を返す。または `DB::transaction()` + `lockForUpdate()` で保護する。

```php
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
```

---

#### N-03: `WillIdUnlinkController` が未定義の `is_passwordless` 属性を参照

**該当箇所**: `WillIdUnlinkController::__invoke()` 内

```php
$hasPassword = $user->password !== null && ! $user->is_passwordless;
```

**問題**: `is_passwordless` はDB カラムとしてもモデル属性としても定義されていない。未解決事項に「`is_passwordless` フラグの導入を検討する」と記載されているが、コントローラースケルトンでは既に参照している。このまま実装すると、`is_passwordless` が常に `null`（falsy）となり、ランダムパスワードで作成されたアカウントでもパスワードが「存在する」と判定されてしまう。結果として、Will ID のみのユーザーが連携解除でき、ログイン手段を喪失する。

**推奨対応**: 以下のいずれかを設計段階で確定する:

- **案A**: マイグレーションに `is_passwordless` bool カラムを追加し、Will ID 経由の新規ユーザー作成時に `true` を設定する
- **案B**: `is_passwordless` を使わず、パスワードハッシュの有無だけで判定する（Will ID 新規ユーザーの `password` を `null` にする — email と同様に nullable 化）
- **案C**: コントローラースケルトンのコードを `TODO` コメントに変更し、未解決事項として保留する旨を明記する

---

#### N-04: `WillIdStatusController` のコントローラースケルトンが未記載

**該当箇所**: セクション4 エンドポイント一覧

**問題**: `GET /api/auth/willid/status` のエンドポイント仕様（リクエスト・レスポンス）は記載されているが、他の3つのコントローラーとは異なり、`WillIdStatusController` の実装スケルトンが提供されていない。実装は単純だが、他のコントローラーとの一貫性を保つために追加が望ましい。

**推奨対応**:

```php
// app/Http/Controllers/Auth/WillIdStatusController.php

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

---

#### N-05: コールバックの新規ユーザー作成が同一 `sub` の競合リクエストに対して未保護

**該当箇所**: `WillIdCallbackController::__invoke()` の新規ユーザー作成部分

```php
$isNew = false;
if (! $user) {
    $user = User::create([...]);
    $isNew = true;
}
```

**問題**: 同一 `sub` を持つ Will ID ユーザーが初回アクセスで 2 つのリクエストを同時に送信した場合（ダブルタップ等）、両方が `User::where('will_id_sub', $sub)->first()` で `null` を取得し、2 つの `User::create()` が実行される。`will_id_sub` の unique 制約が 1 つを弾くが、`QueryException` の catch がないため 500 エラーが返される。

**推奨対応**: 新規作成処理も `try/catch` で unique 制約違反を捕捉し、既存ユーザーを再取得してトークンを発行する。

```php
if (! $user) {
    try {
        $user = User::create([...]);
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
```

---

### 軽微な問題

#### N-06: `WillIdService` 内の認証失敗ログが不完全

**該当箇所**: `WillIdService::parseAndValidate()` と `HybridAuth::authenticateViaWillId()`

**問題**: `parseAndValidate()` で `WillIdTokenException` が直接スローされるケース（kid 不一致など）は `Log::debug()` を通らない。さらに `HybridAuth::authenticateViaWillId()` は `WillIdTokenException` を catch して `null` を返すだけで、ログを残さない。結果として、JWT 検証失敗の一部がログに記録されず、不正アクセスの検知・デバッグが困難になる可能性がある。

**推奨対応**: `HybridAuth::authenticateViaWillId()` の catch ブロック内に `Log::info()` または `Log::warning()` を追加する。

```php
} catch (WillIdTokenException $e) {
    Log::info('Will ID JWT 認証失敗', ['message' => $e->getMessage()]);
    return null;
}
```

---

#### N-07: `generateUniqueIdentifier()` の競合時リトライなし

**該当箇所**: `User::generateUniqueIdentifier()`

```php
public static function generateUniqueIdentifier(): string
{
    do {
        $identifier = \Illuminate\Support\Str::random(12);
    } while (self::where('identifier', $identifier)->exists());

    return $identifier;
}
```

**問題**: `exists()` チェックと `User::create()` の間にタイムウィンドウがあり、極低確率で衝突が発生しうる。`Str::random(12)` は十分なエントロピーを持つため実運用で問題になる可能性は極めて低いが、堅牢性のために DB の unique 制約違反時のリトライを組み込むと安心できる。

**推奨対応**: 既存コードベースの `generateUniqueIdentifier()` 実装と揃える。特にリトライロジックがなければ、このままで実用上は問題ない（優先度: 低）。

---

## 設計全体の一貫性

### 良好な点

1. **セクション構成の論理性**: `WillIdService`（セクション2）を追加したことで、DB → サービス層 → ミドルウェア → コントローラー → モデル → 設定 → テストという層構造が上から下へ一貫して流れている。

2. **DI パターンの統一**: `HybridAuth`・`WillIdCallbackController`・`WillIdLinkController` の全てが `WillIdService` をコンストラクタインジェクションで受け取る設計で統一されている。

3. **エラーレスポンスの統一**: 全エンドポイントで JSON レスポンスの `message` キーを使用し、`__()` ヘルパーで国際化対応済み。HTTP ステータスコードの使い分け（401/409/422）も適切。

4. **テストケースの対応関係**: 第1回レビューで推奨した8件のテストケースが全て反映され、さらに連携解除の2件が追加されている。テスト一覧は指摘 ID と対応付けられており、トレーサビリティが高い。

5. **レビュー指摘への参照**: 各修正箇所にレビュー ID（C-01、M-07 等）がコメントとして付記されており、修正の経緯と意図が明確に追跡できる。

### 改善が望ましい点

1. **`WillIdStatusController` の欠落**（N-04）: 他の3つのコントローラーにはスケルトンがあるが、StatusController のみ実装がない。

2. **エラーハンドリングの一貫性**（N-02/N-05）: `WillIdCallbackController` では `QueryException` を適切に処理しているが、`WillIdLinkController` と新規ユーザー作成部分では同等の処理がない。全コントローラーで unique 制約違反のハンドリングを統一すべき。

---

## セキュリティ面の残課題

### 対処済み（第1回レビューからの改善）

- ✅ メール自動紐付けのアカウント乗っ取りリスク → `email_verified` 検証 + トランザクション保護
- ✅ null sub による誤認証 → `empty()` チェック追加
- ✅ `X-Device-Id` のサニタイズ → 255文字制限
- ✅ レート制限 → callback エンドポイントに `throttle:30,1`
- ✅ アルゴリズム混同攻撃 → `SignedWith` 制約の防御を明記
- ✅ JWKS 障害時の可用性 → stale-while-revalidate パターン

### 残存するセキュリティ上の考慮事項

| 項目 | 内容 | 影響度 | 備考 |
|---|---|---|---|
| `is_passwordless` 未実装（N-03） | ログイン手段喪失リスク | 中 | 連携解除バリデーションが正しく動作しない |
| link エンドポイントの競合（N-02） | 500 エラー発生の可能性 | 低 | DB unique 制約がデータ整合性は保護 |
| JWT 認証失敗のログ欠落（N-06） | 不正アクセス検知が困難 | 低 | 監査・障害調査に影響 |
| `client_secret` の用途未定義 | config に定義されているが使用箇所がない | 情報 | 不要なら削除推奨 |
| CSRF 対策 | コールバックへの CSRF 攻撃は JWT 検証で防御されるが、state パラメータの検証がない | 情報 | OAuth2 フロー全体の設計は本設計書のスコープ外だが、クライアント側で state を検証する旨の注記があると良い |

---

## 実装準備状況の評価

### 実装に移れる状態か: **条件付きで Yes**

第1回レビューで「実装前に必ず対処すべき」とした重大5件は全て適切に修正されており、中程度・軽微の問題も全件対応済みである。設計書としての完成度は高く、実装チームがこのドキュメントを起点に作業を開始できる品質に達している。

### 実装着手前に対処すべき項目（必須）

| 優先度 | ID | 内容 | 理由 |
|---|---|---|---|
| **高** | N-03 | `is_passwordless` の方針確定 | 連携解除のバリデーションが正しく動作しないため |
| **中** | N-02 | `WillIdLinkController` の競合ハンドリング | 500 エラーがユーザーに返される可能性がある |
| **中** | N-05 | コールバック新規作成の競合ハンドリング | 同上 |

### 実装中に対処可能な項目

| 優先度 | ID | 内容 |
|---|---|---|
| 低 | N-01 | `allowed_algorithms` の整理 |
| 低 | N-04 | `WillIdStatusController` スケルトンの追加 |
| 低 | N-06 | JWT 認証失敗ログの追加 |
| 低 | N-07 | `generateUniqueIdentifier()` のリトライ検討 |

---

## レビューサマリー

| 種別 | 件数 |
|---|---|
| 第1回指摘の修正確認 | 21件中 21件修正済み ✅ |
| 新規 — 中程度の問題 | 5件（N-01〜N-05） |
| 新規 — 軽微な問題 | 2件（N-06〜N-07） |

### 前回との比較

| | 第1回 | 第2回 |
|---|---|---|
| 重大な問題 | 5件 | **0件** |
| 中程度の問題 | 9件 | 5件（新規） |
| 軽微な問題 | 7件 | 2件（新規） |
| 実装着手可否 | ❌ 重大問題の修正が必須 | ✅ 条件付きで着手可能 |

設計書の品質は第1回から大幅に向上している。N-03（`is_passwordless` の方針確定）のみ実装前に決定が必要だが、それ以外は実装フェーズで並行して対処できる水準である。
