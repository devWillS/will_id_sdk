# Will ID認証移行計画書

作成日: 2026-04-04
対象アプリ: conan_tcg / tcg_verse / tsumreco / KIRAQ

---

## 背景と目的

現在、各アプリは独自のSanctum認証（メール＋パスワード）を実装しています。Will IDはOAuth2ベースの統合認証システム（バックエンドはLaravel）で、ユーザーがひとつのアカウントで全アプリにサインインできるようにすることを目的としています。

| 項目 | 現状 | 移行後 |
|---|---|---|
| 認証方式 | アプリ個別のSanctum | Will ID（OAuth2 + PKCE） |
| アカウント管理 | アプリごとに独立 | Will IDアカウントで統合 |
| サポーター照会 | DevWill API（既存） | DevWill API（継続） |
| Flutter SDK | 未導入 | will_id_sdk（完成済み） |

### パイロット戦略

**tcg_verse を先行実装**し、課題の洗い出しと移行プロセスの検証を行います。tcg_verse での移行が安定したことを確認してから conan_tcg に展開します。ユーザー規模が比較的小さい tcg_verse でパイロットすることで、本番リスクを最小化します。

---

## フェーズ全体計画

```
フェーズ0        フェーズ1           フェーズ2       フェーズ3          フェーズ4
[準備]    →    [tcg_verse        → [tcg_verse    → [conan_tcg     → [tsumreco
               パイロット]          移行完了]        展開]             KIRAQ展開]
 2週間           4週間               2週間            6週間              6週間
```

### フェーズ0：準備（目安: 2週間）

**目標:** 移行の土台を作る。この段階ではユーザーへの影響はゼロ。

**Laravel側タスク:**
- Will IDトークン検証ミドルウェア（HybridAuth）の実装
- `users` テーブルへのカラム追加マイグレーション
- アカウント紐付けAPIの実装
- Will ID連携エンドポイントの設計・実装

**Flutter側タスク:**
- will_id_sdk の tcg_verse への統合
- テスト環境でのE2E動作確認（ログイン→API→ログアウト）
- ディープリンク（カスタムURLスキーム）の設定

**完了条件:**
- ステージング環境でWill IDログインが動作する
- 既存Sanctumログインが引き続き動作する
- テストユーザーで紐付けフローが完走する

---

### フェーズ1：tcg_verse パイロット（目安: 4週間）

**目標:** 実ユーザーがWill IDでログインできる状態にする。既存ログインは継続。

**ユーザーから見た変化:**
- ログイン画面に「Will IDでログイン」ボタンが追加される
- 従来のメール＋パスワードログインは引き続き使える
- 初回Will IDログイン時に既存アカウントとの紐付けを案内

**完了条件:**
- Will IDログインの利用率がアクティブユーザーの一定割合に達する
- 重大な不具合が報告されていない

---

### フェーズ2：tcg_verse 移行完了（目安: 2週間）

**目標:** 旧Sanctum認証を廃止し、Will IDのみに一本化する。

**ユーザーから見た変化:**
- 旧メール＋パスワードログインが廃止される
- 未移行ユーザーへ最終案内を送付

**完了条件:**
- 全アクティブユーザーがWill IDアカウントを持っている、または移行済み
- Sanctum関連のコード・テーブルカラムを削除

---

### フェーズ3：conan_tcg 展開（目安: 6週間）

tcg_verse の移行プロセスで得られた知見をもとに conan_tcg に適用します。ユーザー数が多いため、フェーズ1相当の並行運用期間を長めに設けます。

---

### フェーズ4：tsumreco・KIRAQ 展開（目安: 各6週間）

conan_tcg の完了後、順次展開します。各アプリの特性に合わせて移行期間を調整します。

---

## Laravel側の実装タスク

### HybridAuthミドルウェアの設計

既存の Sanctum 認証と Will ID 認証の**両方を受け付ける**ミドルウェアを実装します。移行完了後に Sanctum 側を取り除くことで最終的に Will ID のみにします。

```
リクエスト受信
     ↓
Authorization: Bearer <token> を取得
     ↓
Will ID公開鍵でJWT検証を試みる
     ├─ 成功 → Will IDユーザーとして認証、リクエスト続行
     └─ 失敗（JWTでない / 署名不正）
          ↓
          Sanctumトークンとして検証を試みる
               ├─ 成功 → Sanctumユーザーとして認証、リクエスト続行
               └─ 失敗 → 401 Unauthorized
```

**実装イメージ（PHP）:**

```php
// app/Http/Middleware/HybridAuth.php

namespace App\Http\Middleware;

use Closure;
use Firebase\JWT\JWT;
use Firebase\JWT\JWK;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\PersonalAccessToken;

class HybridAuth
{
    public function handle(Request $request, Closure $next)
    {
        $token = $request->bearerToken();
        if (!$token) {
            return response()->json(['message' => 'Unauthenticated.'], 401);
        }

        // Will IDトークン（JWT）として検証を試みる
        $willIdUser = $this->tryWillIdAuth($token);
        if ($willIdUser) {
            auth()->setUser($willIdUser);
            return $next($request);
        }

        // Sanctumトークンとして検証を試みる（移行期間中のみ）
        $sanctumUser = $this->trySanctumAuth($token);
        if ($sanctumUser) {
            auth()->setUser($sanctumUser);
            return $next($request);
        }

        return response()->json(['message' => 'Unauthenticated.'], 401);
    }

    private function tryWillIdAuth(string $token): ?User
    {
        try {
            // Will ID認証サーバーのJWKS（公開鍵）を取得してJWTを検証
            $jwks = cache()->remember('will_id_jwks', 3600, fn() =>
                Http::get(config('will_id.jwks_uri'))->json()
            );
            $keys = JWK::parseKeySet($jwks);
            $payload = JWT::decode($token, $keys);

            return User::firstOrCreate(
                ['will_id_sub' => $payload->sub],
                ['email' => $payload->email, 'name' => $payload->name]
            );
        } catch (\Throwable) {
            return null;
        }
    }

    private function trySanctumAuth(string $token): ?User
    {
        $pat = PersonalAccessToken::findToken($token);
        return $pat?->tokenable;
    }
}
```

**設定値（config/will_id.php）:**

```php
return [
    'jwks_uri'  => env('WILL_ID_JWKS_URI',  'https://id.will.co.jp/.well-known/jwks.json'),
    'issuer'    => env('WILL_ID_ISSUER',     'https://id.will.co.jp'),
    'audience'  => env('WILL_ID_AUDIENCE',   ''), // クライアントID
];
```

---

### データベースマイグレーション

`users` テーブルに Will ID 連携用のカラムを追加します。既存カラムはそのまま残し、後から削除します。

```php
// database/migrations/xxxx_add_will_id_columns_to_users_table.php

Schema::table('users', function (Blueprint $table) {
    // Will IDのユーザー識別子（sub）— グローバルに一意
    $table->string('will_id_sub')->nullable()->unique()->after('email');

    // Will IDアカウントとの紐付け日時
    $table->timestamp('will_id_linked_at')->nullable()->after('will_id_sub');

    // 既存ユーザーのパスワードはNULL可にしない（移行期間中は残す）
    // フェーズ2完了後に password カラムを nullable に変更またはドロップ
});
```

**フェーズ2完了後に追加するマイグレーション（Sanctum廃止）:**

```php
Schema::table('users', function (Blueprint $table) {
    $table->string('password')->nullable()->change(); // または dropColumn
});
// personal_access_tokens テーブルを削除（Sanctum不要になったら）
```

---

### アカウント紐付けAPIの設計

既存ユーザーが Will ID でログインしたとき、メールアドレスを使って既存アカウントに紐付けます。

**紐付けフロー:**

```
Will IDでログイン（初回）
     ↓
Will IDの sub / email をバックエンドに送信
     ↓
バックエンド: email で既存ユーザーを検索
     ├─ 一致するユーザーあり → will_id_sub を紐付けて認証
     └─ 一致するユーザーなし → 新規ユーザーとして作成
```

**紐付けAPIエンドポイント:**

```
POST /api/auth/will-id/link
Authorization: Bearer <Will IDアクセストークン>

レスポンス:
{
  "user": { ... },
  "is_new_user": false,
  "linked": true
}
```

**新規ユーザーの扱い:**

Will IDでログインしたがバックエンドに対応するアカウントがない場合は、Will IDの `sub`・`email`・`name` から自動でアカウントを作成します。パスワードは不要です（Will IDがIDプロバイダーとなるため）。

---

## Flutter側の実装タスク

### will_id_sdk の統合手順

```yaml
# pubspec.yaml（各アプリ）
dependencies:
  will_id_sdk:
    path: ../will_id_sdk   # または git依存
```

```dart
// main.dart
ProviderScope(
  overrides: [
    willIdConfigProvider.overrideWithValue(
      const WillIdConfig(
        clientId: 'tcg-verse-client-id',
        redirectUri: 'tcgverse://auth/callback',
      ),
    ),
  ],
  child: const TcgVerseApp(),
)
```

プラットフォーム設定（カスタムURLスキーム）は [integration_guide.md](integration_guide.md) のStep 2を参照してください。

---

### ログイン画面の段階的変更

#### ステップ1（フェーズ1）: Will IDボタンを追加

```
┌─────────────────────────────────┐
│                                 │
│  [Will IDでログイン]  ← 新規追加 │
│                                 │
│  ── または ──                   │
│                                 │
│  メールアドレス: [         ]     │
│  パスワード:     [         ]     │
│  [メール/パスワードでログイン]    │
│                                 │
└─────────────────────────────────┘
```

#### ステップ2（フェーズ1後半）: 新規登録はWill IDのみ

```
┌─────────────────────────────────┐
│                                 │
│  [Will IDでログイン]             │
│                                 │
│  ── 既存アカウントをお持ちの方 ──  │
│                                 │
│  メールアドレス: [         ]     │
│  パスワード:     [         ]     │
│  [ログイン]                      │
│                                 │
│  ※ 新規登録はWill IDのみです     │
│                                 │
└─────────────────────────────────┘
```

#### ステップ3（フェーズ2）: Will IDのみ

```
┌─────────────────────────────────┐
│                                 │
│  [Will IDでログイン]             │
│                                 │
└─────────────────────────────────┘
```

---

### 既存ユーザーへの移行案内UI

**アプリ内バナー（フェーズ1）:**

```dart
class WillIdMigrationBanner extends ConsumerWidget {
  const WillIdMigrationBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ログイン済み かつ Will ID未連携ユーザーにのみ表示
    final user = ref.watch(currentUserProvider).valueOrNull;
    if (user == null || user.willIdLinkedAt != null) {
      return const SizedBox.shrink();
    }

    return MaterialBanner(
      content: const Text('Will IDとアカウントを連携すると、全アプリに同じアカウントでログインできます。'),
      leading: const Icon(Icons.info_outline),
      actions: [
        TextButton(
          onPressed: () => _startLinking(context, ref),
          child: const Text('連携する'),
        ),
        TextButton(
          onPressed: () { /* バナーを閉じる */ },
          child: const Text('後で'),
        ),
      ],
    );
  }
}
```

---

## 段階的移行の詳細設計

### 全体ユーザーフロー

#### 新規ユーザー（フェーズ1以降）

```
アプリ起動
    ↓
ログイン画面（Will IDボタン + 従来ログイン）
    ↓
「Will IDでログイン」タップ
    ↓
外部ブラウザでWill ID認証
    ↓
Will IDアカウント未所持 → 新規登録（Will IDサイト）
    ↓
アプリに戻る（リダイレクト）
    ↓
バックエンドにアカウント自動作成
    ↓
ホーム画面
```

#### 既存ユーザー（移行フロー）

```
アプリ起動（Sanctumセッション継続中）
    ↓
ホーム画面（バナー表示: 「Will IDと連携しませんか？」）
    ↓
「連携する」タップ
    ↓
外部ブラウザでWill ID認証
    ↓
バックエンド: Will ID sub を既存アカウントに紐付け
    ↓
「連携完了」通知表示
    ↓
次回ログインからWill IDが使えるようになる
```

#### 既存ユーザー（移行しないケース）

```
フェーズ2の旧認証廃止期限が近づく
    ↓
アプリ内で警告バナー表示
    ↓
期限当日: 旧ログイン無効化
    ↓
「Will IDへの移行が必要です」画面を表示
    ↓
Will IDを新規登録またはログイン → アカウント紐付け
    ↓
ホーム画面に復帰
```

---

## Xアナウンス計画

### アナウンスのタイミング

| タイミング | 内容 | 目安時期 |
|---|---|---|
| フェーズ1開始1週間前 | 事前告知（Will IDログイン追加のお知らせ） | フェーズ1前 |
| フェーズ1リリース当日 | 移行開始告知 | フェーズ1開始日 |
| フェーズ2開始2週間前 | 旧ログイン廃止予告 | フェーズ2前 |
| フェーズ2完了当日 | 移行完了告知 | フェーズ2完了日 |

### 告知文案

#### パターン1：事前告知（移行開始1週間前）

```
【お知らせ】近日中に #tcg_verse のログイン方法が変わります📣

「Will IDでログイン」機能が追加されます！
Will IDひとつで、複数のサービスにかんたんログインが可能になります✨

既存のメール・パスワードログインは引き続き使えます。
移行方法は改めてお知らせします。

詳細はリリースノートをご確認ください。
#tcg_verse #アップデート
```

#### パターン2：移行開始（リリース当日）

```
【アップデート】tcg_verse が Will IDに対応しました🎉

ログイン画面に「Will IDでログイン」ボタンが追加されています。
Will IDをお持ちの方はそちらからサインインできます。

既存のメール・パスワードも引き続きご利用いただけます（移行期間中）。

▶ Will IDをお持ちでない方は無料で登録できます
#tcg_verse #WillID
```

#### パターン3：旧認証廃止予告

```
【重要なお知らせ】tcg_verse の旧ログイン方法が〇月〇日に終了します

現在メール・パスワードでログインされている方は、
それまでにWill IDとのアカウント連携をお願いします🙏

アプリを開いて「Will IDと連携する」バナーをタップするだけで完了します！

ご不明な点はDMまでお気軽にどうぞ。
#tcg_verse #WillID
```

---

## リスクと対策

### リスク1: 既存ユーザーがWill IDアカウントを作らない

**影響:** 旧認証廃止後にログインできなくなりデータにアクセスできなくなる。

**対策:**

| 対策 | 内容 |
|---|---|
| 段階的な移行期間 | 最低4週間の猶予期間を設ける |
| プッシュ通知 | 期限1週間前・3日前・前日にプッシュ通知を送る |
| アプリ内バナー | ログインのたびに連携を促すバナーを表示 |
| 緊急連絡手段 | 万が一ログインできなくなった場合のサポート窓口を用意 |
| データ保護 | 移行期限後も一定期間（例: 3ヶ月）はデータを保持し、本人確認で復旧対応できるようにする |

---

### リスク2: データ紐付けの不整合

**影響:** 異なるユーザーのデータが誤って紐付けられる、または紐付けが重複する。

**対策:**

| 対策 | 内容 |
|---|---|
| メールアドレス照合 | 紐付けはメールアドレスの完全一致のみで行う |
| `will_id_sub` のUNIQUE制約 | DB制約で二重紐付けを物理的に防ぐ |
| 手動確認フロー | メールが一致しない場合は自動紐付けを行わず、ユーザーに確認を求める |
| 操作ログ | 紐付け操作のタイムスタンプ・IPアドレスをログに保存 |
| ロールバック手順 | 紐付けを元に戻すAPIを管理者向けに用意する |

---

### リスク3: 移行期間中の二重認証の運用コスト

**影響:** Sanctum と Will ID の両方を維持するため、バグ修正・セキュリティ対応のコストが倍増する。

**対策:**

| 対策 | 内容 |
|---|---|
| 移行期間の明確な上限設定 | 各アプリで最長8週間と決め、延長しない |
| HybridAuthミドルウェアの集約 | 認証ロジックを一箇所に集め、変更箇所を最小化する |
| 早期移行インセンティブ | Will IDに早期連携したユーザーにポイント・バッジ等の特典を付与する |
| 移行進捗のダッシュボード | 未移行ユーザー数を日次で確認し、施策の効果を測定する |

---

## タスクチェックリスト

### フェーズ0: 準備

#### Laravel（バックエンド）

- [ ] `firebase/php-jwt` または同等ライブラリを導入
- [ ] Will ID JWKSエンドポイントの確認（`/.well-known/jwks.json`）
- [ ] `HybridAuth` ミドルウェアの実装
- [ ] `config/will_id.php` 設定ファイルの作成
- [ ] `.env.staging` に `WILL_ID_JWKS_URI`・`WILL_ID_ISSUER`・`WILL_ID_AUDIENCE` を追加
- [ ] `users` テーブルに `will_id_sub`・`will_id_linked_at` カラムを追加するマイグレーション作成・実行
- [ ] `POST /api/auth/will-id/link` エンドポイントの実装
- [ ] 既存ユーザーとWill IDの紐付けロジック（メールアドレス照合）の実装
- [ ] 新規ユーザー自動作成ロジックの実装
- [ ] ステージング環境でのE2Eテスト（Will IDログイン→API呼び出し→レスポンス確認）
- [ ] ステージング環境でのSanctum並行動作テスト

#### Flutter（tcg_verse）

- [ ] `pubspec.yaml` に `will_id_sdk` を追加
- [ ] `flutter pub get` 実行
- [ ] iOS `Info.plist` にカスタムURLスキーム（`tcgverse`）を追加
- [ ] Android `AndroidManifest.xml` にインテントフィルターを追加
- [ ] `main.dart` で `willIdConfigProvider` を override
- [ ] ディープリンクハンドラーの実装（`uni_links` 等）
- [ ] ステージング環境でのWill IDログイン動作確認

---

### フェーズ1: tcg_verse パイロット

#### Laravel

- [ ] 本番環境の `.env` に Will ID関連の環境変数を追加
- [ ] `HybridAuth` ミドルウェアを本番APIルートに適用
- [ ] アカウント紐付けAPIを本番デプロイ

#### Flutter（tcg_verse）

- [ ] ログイン画面に「Will IDでログイン」ボタンを追加
- [ ] 既存ログインフォームを残した並行UI実装
- [ ] 初回Will IDログイン時の紐付けフロー実装
- [ ] ログイン済みユーザー向け移行案内バナーの実装
- [ ] TestFlightまたはInternal Testingで動作確認
- [ ] 本番リリース
- [ ] Xアナウンス（パターン2: 移行開始）

#### 監視

- [ ] Will IDログイン利用率のトラッキング開始
- [ ] エラー率の監視（Sanctum/Will ID各認証のエラーログ）

---

### フェーズ2: tcg_verse 移行完了

- [ ] 未移行ユーザー数の確認
- [ ] 旧認証廃止日をXでアナウンス（パターン3）
- [ ] アプリ内で廃止期限の警告バナー表示
- [ ] 廃止期限当日: ログイン画面からSanctumフォームを削除してリリース
- [ ] `HybridAuth` から Sanctum 検証ロジックを削除
- [ ] `password` カラムを nullable に変更するマイグレーション実行
- [ ] Xアナウンス（移行完了）

---

### フェーズ3: conan_tcg 展開

- [ ] tcg_verseの移行で得られた課題・知見をドキュメント化
- [ ] conan_tcg バックエンドに同じミドルウェアを適用
- [ ] conan_tcg Flutterアプリに will_id_sdk を統合
- [ ] フェーズ1〜2と同じプロセスを実施

---

### フェーズ4: tsumreco・KIRAQ 展開

- [ ] tsumreco バックエンドに適用
- [ ] tsumreco Flutterアプリに統合
- [ ] KIRAQ バックエンドに適用
- [ ] KIRAQ Flutterアプリに統合

---

### 移行完了後の後片付け

- [ ] 全アプリで `personal_access_tokens` テーブルが空であることを確認
- [ ] Sanctum パッケージをすべてのバックエンドから削除
- [ ] `HybridAuth` ミドルウェアを `WillIdAuth` に置き換え（Sanctumのフォールバックを削除）
- [ ] 旧認証関連のコード・テスト・マイグレーションを削除
- [ ] will_id_sdk ドキュメントを最新状態に更新

---

## 次のアクション（直近でやること）

1. **Will IDチームに確認**: クライアントID・JWKSエンドポイント・リダイレクトURIの発行を依頼
2. **ステージング環境の準備**: `conan_tcg_backend` のステージングに `.env` 変数を追加
3. **`HybridAuth` ミドルウェアの実装開始**: フェーズ0のLaravelタスクに着手
4. **tcg_verse Flutterへの will_id_sdk 統合**: `pubspec.yaml` 追加とプラットフォーム設定
5. **Xアナウンスの文面を最終確認**: パターン1（事前告知）の日付・文面を確定
