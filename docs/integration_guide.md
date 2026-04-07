# 導入ガイド

KIRAQ・tsumreco・conan_tcg への will_id_sdk 導入手順を解説します。

---

## 共通の前提条件

- Will IDチームから発行された **クライアントID** を取得済みであること
- アプリ固有の **カスタムURLスキーム**（例: `kiraq://`）を決定済みであること
- Flutter 3.24.0 以上、Dart 3.5.0 以上

---

## Step 1: pubspec.yaml に追加する

各アプリの `pubspec.yaml` に依存を追加して `flutter pub get` を実行します。

```yaml
dependencies:
  will_id_sdk:
    path: ../will_id_sdk   # モノレポ構成の場合

  # または git依存の場合:
  # will_id_sdk:
  #   git:
  #     url: https://github.com/your-org/will_id_sdk.git
  #     ref: v0.1.0
```

```bash
flutter pub get
```

---

## Step 2: プラットフォーム設定

### iOS（Info.plist）

カスタムURLスキームを登録します。

```xml
<!-- ios/Runner/Info.plist -->
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleURLName</key>
    <string>will_id_auth</string>
    <key>CFBundleURLSchemes</key>
    <array>
      <!-- KIRAQ の場合 -->
      <string>kiraq</string>
    </array>
  </dict>
</array>
```

`flutter_secure_storage` のKeychain共有を無効化するためにEntitlementsの設定も確認してください（通常はデフォルトで問題ありません）。

### Android（AndroidManifest.xml）

インテントフィルターを追加してカスタムスキームを登録します。

```xml
<!-- android/app/src/main/AndroidManifest.xml -->
<activity
  android:name=".MainActivity"
  android:exported="true"
  ...>

  <!-- 既存のインテントフィルター -->
  <intent-filter>
    <action android:name="android.intent.action.MAIN"/>
    <category android:name="android.intent.category.LAUNCHER"/>
  </intent-filter>

  <!-- Will ID リダイレクト用 -->
  <intent-filter android:autoVerify="true">
    <action android:name="android.intent.action.VIEW"/>
    <category android:name="android.intent.category.DEFAULT"/>
    <category android:name="android.intent.category.BROWSABLE"/>
    <!-- KIRAQ の場合 -->
    <data android:scheme="kiraq" android:host="auth" android:pathPrefix="/callback"/>
  </intent-filter>
</activity>
```

---

## Step 3: main.dart で SDK を初期化する

`willIdConfigProvider` をアプリ固有の値で override します。

### 方法A: 定数で設定する

```dart
// lib/main.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:will_id_sdk/will_id_sdk.dart';

void main() {
  runApp(
    ProviderScope(
      overrides: [
        willIdConfigProvider.overrideWithValue(
          const WillIdConfig(
            clientId: 'kiraq-production-client-id',
            redirectUri: 'kiraq://auth/callback',
          ),
        ),
      ],
      child: const KiraqApp(),
    ),
  );
}
```

### 方法B: 環境変数から読み込む

```dart
void main() {
  runApp(
    ProviderScope(
      overrides: [
        willIdConfigProvider.overrideWithValue(
          WillIdConfig.fromEnvironment(),
        ),
      ],
      child: const KiraqApp(),
    ),
  );
}
```

```bash
flutter run \
  --dart-define=willIdClientId=kiraq-production-client-id \
  --dart-define=willIdRedirectUri=kiraq://auth/callback
```

### アプリ別設定値

| アプリ | clientId | redirectUri |
|--------|----------|-------------|
| KIRAQ | `kiraq-production-client-id` | `kiraq://auth/callback` |
| tsumreco | `tsumreco-production-client-id` | `tsumreco://auth/callback` |
| conan_tcg | `conan-tcg-production-client-id` | `conantcg://auth/callback` |

---

## Step 4: ディープリンクハンドラーを設定する

認証後のブラウザリダイレクトをアプリで受け取るために、ディープリンクの処理を設定します。`uni_links` パッケージを使う例を示します。

```yaml
# pubspec.yaml（各アプリ）
dependencies:
  uni_links: ^0.5.1
```

```dart
// lib/app.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uni_links/uni_links.dart';
import 'package:will_id_sdk/will_id_sdk.dart';

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  StreamSubscription? _linkSub;

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
  }

  Future<void> _initDeepLinks() async {
    // アプリが閉じた状態からのリダイレクト（cold start）
    final initialUri = await getInitialUri();
    if (initialUri != null) {
      _handleUri(initialUri);
    }

    // アプリがバックグラウンドにいる状態からのリダイレクト（warm start）
    _linkSub = uriLinkStream.listen(_handleUri);
  }

  void _handleUri(Uri uri) {
    final authClient = ref.read(willIdAuthClientProvider);
    authClient.handleRedirect(uri);
    // handleRedirect の完了後に authStateProvider を更新
    ref.invalidate(authStateProvider);
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const AuthGate();
}
```

---

## Step 5: AuthGate（認証状態による画面切り替え）

```dart
// lib/screens/auth_gate.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:will_id_sdk/will_id_sdk.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return authState.when(
      // セッション復元中
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      // 復元エラー（StorageException など）
      error: (error, _) => Scaffold(
        body: Center(child: Text('起動エラー: $error')),
      ),
      // 未ログイン
      data: (token) => token == null ? const LoginScreen() : const HomeScreen(),
    );
  }
}
```

---

## Step 6: ログイン画面を実装する

```dart
// lib/screens/login_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:will_id_sdk/will_id_sdk.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _loading = false;
  String? _error;

  Future<void> _login() async {
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(willIdAuthClientProvider).login();
      ref.invalidate(authStateProvider);
    } on AuthCancelledException {
      // キャンセルは無視
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FilledButton(
              onPressed: _loading ? null : _login,
              child: _loading
                  ? const SizedBox(
                      width: 20, height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Will IDでログイン'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
          ],
        ),
      ),
    );
  }
}
```

---

## Step 7: ユーザー情報を表示する

```dart
// lib/widgets/user_profile.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:will_id_sdk/will_id_sdk.dart';

class UserProfile extends ConsumerWidget {
  const UserProfile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(currentUserProvider).when(
      loading: () => const CircularProgressIndicator(),
      error: (e, _) => Text(
        e is AuthException ? e.message : 'エラーが発生しました',
        style: const TextStyle(color: Colors.red),
      ),
      data: (user) {
        if (user == null) return const SizedBox.shrink();
        return ListTile(
          leading: user.picture != null
              ? CircleAvatar(backgroundImage: NetworkImage(user.picture!))
              : const CircleAvatar(child: Icon(Icons.person)),
          title: Text(user.name ?? user.nickname ?? 'ユーザー'),
          subtitle: Text(user.email ?? ''),
        );
      },
    );
  }
}
```

---

## Step 8: サポーター機能の出し分け

```dart
// lib/widgets/supporter_gate.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:will_id_sdk/will_id_sdk.dart';

/// サポーター会員のみに表示するコンテンツのラッパー
class SupporterGate extends ConsumerWidget {
  const SupporterGate({
    super.key,
    required this.child,
    this.fallback = const SizedBox.shrink(),
  });

  final Widget child;
  final Widget fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(supporterStatusProvider).when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => fallback,
      data: (status) => status?.isSupporter == true ? child : fallback,
    );
  }
}
```

使用例：

```dart
SupporterGate(
  child: const PremiumVideoPlayer(),
  fallback: OutlinedButton(
    onPressed: () => _showUpgradeDialog(context),
    child: const Text('サポーターになる'),
  ),
)
```

---

## Step 9: ログアウトを実装する

```dart
Future<void> _logout(BuildContext context, WidgetRef ref) async {
  await ref.read(willIdAuthClientProvider).logout();
  ref.invalidate(authStateProvider);
  // ログイン画面への遷移は AuthGate が自動で行う
}
```

---

## バックエンド仲介型フロー（Step 10〜12）

自社バックエンドを経由してアプリ固有トークン（Sanctum等）を発行する場合のフローです。

---

### Step 10: BackendAuthClient を設定する

```dart
void main() {
  final config = const WillIdConfig(
    clientId: 'your-client-id',
    redirectUri: 'yourapp://auth/callback',
  );

  runApp(
    ProviderScope(
      overrides: [
        willIdConfigProvider.overrideWithValue(config),
        backendAuthClientProvider.overrideWithValue(
          BackendAuthClient(
            config: config,
            backendBaseUrl: 'https://api.myapp.com',
            callbackPath: '/api/auth/willid/callback',
          ),
        ),
      ],
      child: const MyApp(),
    ),
  );
}
```

---

### Step 11: WebView でログインフローを実装する

```dart
class WillIdLoginScreen extends ConsumerStatefulWidget {
  const WillIdLoginScreen({super.key});

  @override
  ConsumerState<WillIdLoginScreen> createState() => _WillIdLoginScreenState();
}

class _WillIdLoginScreenState extends ConsumerState<WillIdLoginScreen> {
  late final AuthorizeRequest _request;

  @override
  void initState() {
    super.initState();
    final authClient = ref.read(willIdAuthClientProvider);
    _request = authClient.buildAuthorizeRequest();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Will IDでログイン')),
      body: WebView(
        initialUrl: _request.url.toString(),
        onNavigationRequest: (request) {
          final uri = Uri.parse(request.url);
          final config = ref.read(willIdConfigProvider);

          if (uri.toString().startsWith(config.redirectUri)) {
            final code = uri.queryParameters['code'];
            if (code != null) {
              _handleCode(code);
            }
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        },
      ),
    );
  }

  Future<void> _handleCode(String code) async {
    final backendAuth = ref.read(backendAuthClientProvider)!;
    try {
      await backendAuth.loginWithCode(
        AuthCodeResult(
          code: code,
          codeVerifier: _request.codeVerifier,
        ),
      );
      ref.invalidate(appSessionProvider);
      if (mounted) Navigator.pop(context);
    } on TokenExchangeException catch (e) {
      // エラーハンドリング
    }
  }
}
```

---

### Step 12: AuthGate をバックエンド仲介型に対応する

```dart
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionState = ref.watch(appSessionProvider);

    return sessionState.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        body: Center(child: Text('エラー: $error')),
      ),
      data: (session) =>
          session != null ? const HomeScreen() : const LoginScreen(),
    );
  }
}
```

---

## トラブルシューティング

導入時によく発生する問題については [troubleshooting.md](troubleshooting.md) を参照してください。

---

## アプリ別チェックリスト

### KIRAQ

- [ ] `clientId` = `kiraq-production-client-id`（Will IDチームに確認）
- [ ] `redirectUri` = `kiraq://auth/callback`
- [ ] iOS `Info.plist` に `kiraq` スキームを追加
- [ ] Android `AndroidManifest.xml` にインテントフィルターを追加
- [ ] `flutter pub get` 実行済み

### tsumreco

- [ ] `clientId` = `tsumreco-production-client-id`（Will IDチームに確認）
- [ ] `redirectUri` = `tsumreco://auth/callback`
- [ ] iOS `Info.plist` に `tsumreco` スキームを追加
- [ ] Android `AndroidManifest.xml` にインテントフィルターを追加
- [ ] `flutter pub get` 実行済み

### conan_tcg

- [ ] `clientId` = `conan-tcg-production-client-id`（Will IDチームに確認）
- [ ] `redirectUri` = `conantcg://auth/callback`
- [ ] iOS `Info.plist` に `conantcg` スキームを追加
- [ ] Android `AndroidManifest.xml` にインテントフィルターを追加
- [ ] `flutter pub get` 実行済み
