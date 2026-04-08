# will_id_sdk

KIRAQ・tsumreco・conan_tcg の3アプリで共通利用する、Will ID OAuth2認証SDKです。

## 機能一覧

- **OAuth2 Authorization Code Flow + PKCE** に完全準拠した安全な認証
- **アプリ内WebView認証** — `WillIdWebView` ウィジェットで認可フローを表示
- **id_token フロー** — フロントエンドが直接 `id_token` を取得してバックエンドへ送信
- **Will ID 連携機能** — link / unlink / status の管理
- **セッション永続化** — `flutter_secure_storage` によるキーチェーン/Keystore保存
- **セッション復元** — アプリ起動時に前回のログイン状態を自動復元
- **Riverpod AsyncNotifier** — `willIdAuthProvider` ひとつで認証状態を一元管理
- **型安全な例外** — `AuthException` のサブクラスで原因ごとにハンドリング可能

## 認証フロー

```
Flutter (WillIdWebView)
  → Will ID 認可ページ
  → PKCE code 取得
  → Will ID /oauth2/token に POST → id_token 取得
  → アプリバックエンド /auth/willid/callback に POST (will_id_token)
  → Sanctum トークン（AppSession）発行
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

### 1. main.dart で SDK を初期化する

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:will_id_sdk/will_id_sdk.dart';

void main() {
  runApp(
    ProviderScope(
      overrides: [
        // WillIdConfig を設定
        willIdConfigProvider.overrideWithValue(
          const WillIdConfig(
            clientId: 'your-client-id',
            redirectUri: 'yourapp://auth/callback',
            authBaseUrl: 'https://devwill.net',
          ),
        ),
        // BackendAuthClient を設定（必須）
        backendAuthClientProvider.overrideWithValue(
          BackendAuthClient(
            config: const WillIdConfig(
              clientId: 'your-client-id',
              redirectUri: 'yourapp://auth/callback',
            ),
            backendBaseUrl: 'https://api.myapp.com',
            callbackPath: '/auth/willid/callback',
          ),
        ),
      ],
      child: const MyApp(),
    ),
  );
}
```

### 2. AuthGate（認証状態による画面切り替え）

```dart
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(willIdAuthProvider);
    return authAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        body: Center(child: Text('エラー: $error')),
      ),
      data: (state) => state.status == WillIdAuthStatus.authenticated
          ? const HomeScreen()
          : const LoginScreen(),
    );
  }
}
```

### 3. ログイン画面（WillIdWebView）

```dart
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  Future<void> _login() async {
    final config = ref.read(willIdConfigProvider);

    final result = await Navigator.push<WillIdAuthResult>(
      context,
      MaterialPageRoute(
        builder: (_) => WillIdWebView(
          config: config,
          onResult: (r) => Navigator.pop(context, r),
          onError: (error) {
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('認証エラー: $error')),
            );
          },
          onCancel: () => Navigator.pop(context),
        ),
      ),
    );

    if (result == null || !mounted) return;
    await ref.read(willIdAuthProvider.notifier).loginWithWillIdResult(result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: FilledButton(
          onPressed: _login,
          child: const Text('Will IDでログイン'),
        ),
      ),
    );
  }
}
```

### 4. ホーム画面でセッション情報を使う

```dart
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(currentSessionProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('ホーム'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () =>
                ref.read(willIdAuthProvider.notifier).logout(),
          ),
        ],
      ),
      body: Column(
        children: [
          if (session != null) ...[
            Text('Token: ${session.token}'),
            Text('Will ID連携: ${session.willIdLinked ? "済み" : "未連携"}'),
          ],
        ],
      ),
    );
  }
}
```

### 5. Will ID 連携 / 連携解除

```dart
// 連携（WillIdWebView を使って id_token を取得し linkWillId を呼ぶ）
final result = await Navigator.push<WillIdAuthResult>(
  context,
  MaterialPageRoute(
    builder: (_) => WillIdWebView(
      config: config,
      onResult: (r) => Navigator.pop(context, r),
      onError: (_) => Navigator.pop(context),
      onCancel: () => Navigator.pop(context),
    ),
  ),
);
if (result != null) {
  await ref.read(willIdAuthProvider.notifier).linkWillId(result);
}

// 連携解除
await ref.read(willIdAuthProvider.notifier).unlinkWillId();

// ステータス更新
await ref.read(willIdAuthProvider.notifier).refreshWillIdStatus();
```

## exampleアプリの実行

```bash
cd will_id_sdk/example
flutter run
```

exampleアプリを起動すると設定画面が表示されます。Client ID・Redirect URI・バックエンド URL を入力して動作確認できます。

確認できること：

- WillIdWebView を使ったログイン・ログアウト
- セッション情報（トークン・ユーザー情報）の表示
- Will ID 連携・連携解除

## ドキュメント

| ドキュメント | 内容 |
|---|---|
| [導入ガイド](docs/integration_guide.md) | 各アプリへのステップバイステップ導入手順（プラットフォーム設定含む） |
| [認証フロー詳細](docs/auth_flow.md) | OAuth2 + PKCEの仕組みとシーケンス図 |
| [トラブルシューティング](docs/troubleshooting.md) | よくあるエラーと対処法 |
| [CHANGELOG](CHANGELOG.md) | バージョン履歴 |

## 必要環境

- Flutter 3.24.0 以上
- Dart 3.5.0 以上
- iOS 11.0 以上 / Android API 19 以上
