# will_id_sdk

KIRAQ・tsumreco・conan_tcg の3アプリで共通利用する、Will ID OAuth2認証SDKです。

## 機能一覧

- **OAuth2 Authorization Code Flow + PKCE** に完全準拠した安全な認証
- **2つの認証フロー** — Will ID直接フロー / バックエンド仲介型フロー
- **WebView / 外部ブラウザ対応** — `buildAuthorizeRequest()` で認可URLを構築し、任意の方法で開ける
- **アクセストークンの自動リフレッシュ** — 期限切れを検知して透過的にリフレッシュ
- **セッション永続化** — `flutter_secure_storage` によるキーチェーン/Keystore保存
- **セッション復元** — アプリ起動時に前回のログイン状態を自動復元
- **Riverpod Provider** — `authStateProvider`・`currentUserProvider` などすぐ使えるProvider群
- **型安全な例外** — `AuthException` のサブクラスで原因ごとにハンドリング可能
- **ユーザー情報取得** — `/userinfo` エンドポイント経由で名前・メール・アバターを取得
- **サポーターステータス取得** — プラン名・有効期限を取得してUI出し分けに利用可能
- **環境変数設定** — `--dart-define` による設定注入に対応

## 認証フローの選択

| フロー | ユースケース | クラス |
|--------|-------------|--------|
| **直接フロー** | Will IDサーバーと直接トークン交換 | `WillIdAuthClient` |
| **バックエンド仲介型フロー** | 自社バックエンドを経由（Sanctum等のアプリトークン発行） | `BackendAuthClient` |

### 直接フロー

```
Flutter → Will ID認可 → code取得 → Will IDサーバーでtoken交換 → AuthToken
```

### バックエンド仲介型フロー

```
Flutter → Will ID認可 → code取得 → 自社バックエンドに送信 → バックエンドがJWT検証 → アプリトークン発行 → AppSession
```

## インストール

### path依存（モノレポ・ローカル開発向け）

```yaml
# pubspec.yaml
dependencies:
  will_id_sdk:
    path: ../will_id_sdk
```

### git依存（本番運用向け）

```yaml
# pubspec.yaml
dependencies:
  will_id_sdk:
    git:
      url: https://github.com/your-org/will_id_sdk.git
      ref: main
```

## クイックスタート

### A. 直接フロー（外部ブラウザ）

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:will_id_sdk/will_id_sdk.dart';

void main() {
  runApp(
    ProviderScope(
      overrides: [
        willIdConfigProvider.overrideWithValue(
          const WillIdConfig(
            clientId: 'your-client-id',
            redirectUri: 'yourapp://callback',
          ),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

// ログイン
final authClient = ref.read(willIdAuthClientProvider);
await authClient.login();
ref.invalidate(authStateProvider);
```

### B. 直接フロー（WebView / カスタムUI）

```dart
// 1. 認可リクエストを構築
final request = authClient.buildAuthorizeRequest();

// 2. request.url を WebView 等で開き、リダイレクトからcodeを取得

// 3. トークン交換
final token = await authClient.exchangeAuthCode(
  AuthCodeResult(code: code, codeVerifier: request.codeVerifier),
);
ref.invalidate(authStateProvider);
```

### C. バックエンド仲介型フロー

```dart
void main() {
  runApp(
    ProviderScope(
      overrides: [
        willIdConfigProvider.overrideWithValue(
          const WillIdConfig(
            clientId: 'your-client-id',
            redirectUri: 'yourapp://callback',
          ),
        ),
        backendAuthClientProvider.overrideWithValue(
          BackendAuthClient(
            config: const WillIdConfig(
              clientId: 'your-client-id',
              redirectUri: 'yourapp://callback',
            ),
            backendBaseUrl: 'https://api.myapp.com',
            callbackPath: '/api/auth/willid/callback',
          ),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

// ログイン
final authClient = ref.read(willIdAuthClientProvider);
final backendAuth = ref.read(backendAuthClientProvider)!;

final request = authClient.buildAuthorizeRequest();
// WebView等で request.url を開き、codeを取得

final session = await backendAuth.loginWithCode(
  AuthCodeResult(code: code, codeVerifier: request.codeVerifier),
);
ref.invalidate(appSessionProvider);
// session.token でアプリバックエンドのAPIにアクセス可能
```

### D. 環境変数からの設定読み込み

```dart
// main.dart
willIdConfigProvider.overrideWithValue(
  WillIdConfig.fromEnvironment(),
),

// 実行時
// flutter run --dart-define=willIdClientId=xxx --dart-define=willIdRedirectUri=xxx
```

## リダイレクトの処理

ブラウザ/WebViewからのリダイレクトを受け取ったら処理します。

```dart
// uni_links などのディープリンクパッケージと組み合わせる
uriLinkStream.listen((uri) {
  if (uri != null) {
    ref.read(willIdAuthClientProvider).handleRedirect(uri);
    ref.invalidate(authStateProvider);
  }
});
```

## ユーザー情報・サポーターステータス

```dart
// ユーザー情報
final userAsync = ref.watch(currentUserProvider);

// サポーターステータス
final statusAsync = ref.watch(supporterStatusProvider);
statusAsync.when(
  data: (status) => status?.isSupporter == true
      ? const PremiumContent()
      : const UpgradeBanner(),
  // ...
);
```

## exampleアプリの実行

```bash
cd will_id_sdk/example
flutter run --dart-define=willIdClientId=xxx --dart-define=willIdRedirectUri=xxx
```

exampleアプリで確認できること：

- 直接フロー（外部ブラウザ）でのログイン・ログアウト
- バックエンド仲介型フロー（WebView）でのログイン
- ユーザー情報・サポーターステータスの表示
- トークン情報のデバッグ表示

## ドキュメント

| ドキュメント | 内容 |
|---|---|
| [APIリファレンス](docs/api_reference.md) | 全公開クラス・メソッドの詳細仕様 |
| [導入ガイド](docs/integration_guide.md) | 各アプリへのステップバイステップ導入手順 |
| [認証フロー詳細](docs/auth_flow.md) | OAuth2 + PKCEの仕組みとシーケンス図 |
| [トラブルシューティング](docs/troubleshooting.md) | よくあるエラーと対処法 |
| [CHANGELOG](CHANGELOG.md) | バージョン履歴 |

## 必要環境

- Flutter 3.24.0 以上
- Dart 3.5.0 以上
- iOS 12.0 以上 / Android API 23 以上
