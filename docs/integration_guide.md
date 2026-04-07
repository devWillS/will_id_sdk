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
  #     ref: v0.3.0
```

```bash
flutter pub get
```

---

## Step 2: プラットフォーム設定

### iOS

#### Podfile — minimum deployment target

`flutter_inappwebview` v6 は iOS 11.0 以上が必要です。`ios/Podfile` を確認してください。

```ruby
# ios/Podfile
platform :ios, '11.0'
```

#### Info.plist — カスタムURLスキーム

認可後のリダイレクトを受け取るために、カスタムURLスキームを登録します。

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

#### Info.plist — HTTP 許可（開発環境のみ）

開発環境で HTTP のバックエンドに接続する場合は `NSAppTransportSecurity` を設定します。
**本番環境では HTTPS を使用し、この設定は削除してください。**

```xml
<!-- ios/Runner/Info.plist（開発環境のみ） -->
<key>NSAppTransportSecurity</key>
<dict>
  <key>NSAllowsArbitraryLoads</key>
  <true/>
</dict>
```

---

### Android

#### build.gradle — minSdkVersion

`flutter_inappwebview` v6 は API 19 (Android 4.4) 以上が必要です。
`android/app/build.gradle` を確認してください。

```gradle
android {
    defaultConfig {
        minSdkVersion 19
        // ...
    }
}
```

#### AndroidManifest.xml — INTERNET パーミッション

```xml
<!-- android/app/src/main/AndroidManifest.xml -->
<uses-permission android:name="android.permission.INTERNET"/>
```

#### AndroidManifest.xml — HTTP 許可（開発環境のみ）

開発環境で HTTP のバックエンドに接続する場合は `usesCleartextTraffic` を設定します。
**本番環境では削除してください。**

```xml
<!-- android/app/src/main/AndroidManifest.xml（開発環境のみ） -->
<application
    android:usesCleartextTraffic="true"
    ...>
```

#### ProGuard ルール（リリースビルド時）

リリースビルドで難読化を行う場合は `android/app/proguard-rules.pro` に以下を追加します。

```pro
# flutter_inappwebview
-keep class com.pichillilorenzo.flutter_inappwebview.** { *; }

# dio
-keep class io.flutter.plugins.** { *; }
```

---

## Step 3: main.dart で SDK を初期化する

`willIdConfigProvider` と `backendAuthClientProvider` をアプリ固有の値でオーバーライドします。

```dart
// lib/main.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:will_id_sdk/will_id_sdk.dart';

void main() {
  const config = WillIdConfig(
    clientId: 'kiraq-production-client-id',
    redirectUri: 'kiraq://auth/callback',
    authBaseUrl: 'https://devwill.net',
  );

  runApp(
    ProviderScope(
      overrides: [
        willIdConfigProvider.overrideWithValue(config),
        backendAuthClientProvider.overrideWithValue(
          BackendAuthClient(
            config: config,
            backendBaseUrl: 'https://api.myapp.com',
            callbackPath: '/auth/willid/callback',
          ),
        ),
      ],
      child: const KiraqApp(),
    ),
  );
}
```

### アプリ別設定値

| アプリ | clientId | redirectUri |
|--------|----------|-------------|
| KIRAQ | `kiraq-production-client-id` | `kiraq://auth/callback` |
| tsumreco | `tsumreco-production-client-id` | `tsumreco://auth/callback` |
| conan_tcg | `conan-tcg-production-client-id` | `conantcg://auth/callback` |

---

## Step 4: AuthGate（認証状態による画面切り替え）

```dart
// lib/screens/auth_gate.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:will_id_sdk/will_id_sdk.dart';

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
        body: Center(child: Text('起動エラー: $error')),
      ),
      data: (state) => state.status == WillIdAuthStatus.authenticated
          ? const HomeScreen()
          : const LoginScreen(),
    );
  }
}
```

---

## Step 5: ログイン画面を実装する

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

  Future<void> _login() async {
    final config = ref.read(willIdConfigProvider);
    setState(() => _loading = true);

    WillIdAuthResult? result;
    try {
      result = await Navigator.push<WillIdAuthResult>(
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
    } finally {
      if (mounted) setState(() => _loading = false);
    }

    if (result == null || !mounted) return;

    setState(() => _loading = true);
    try {
      await ref
          .read(willIdAuthProvider.notifier)
          .loginWithWillIdResult(result);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authAsync = ref.watch(willIdAuthProvider);
    final errorMessage = authAsync.whenOrNull(
      data: (state) => state.error?.message,
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FilledButton(
                onPressed: _loading ? null : _login,
                child: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Will IDでログイン'),
              ),
              if (errorMessage != null) ...[
                const SizedBox(height: 16),
                Text(
                  errorMessage,
                  style: const TextStyle(color: Colors.red),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
```

---

## Step 6: セッション情報を使う

```dart
// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:will_id_sdk/will_id_sdk.dart';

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
      body: session == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ListTile(
                  title: const Text('Token'),
                  subtitle: Text(session.token),
                ),
                ListTile(
                  title: const Text('Will ID連携'),
                  subtitle: Text(session.willIdLinked ? '連携済み' : '未連携'),
                ),
                // session.user から追加情報を取得
                if (session.user?['name'] != null)
                  ListTile(
                    title: const Text('名前'),
                    subtitle: Text(session.user!['name'].toString()),
                  ),
              ],
            ),
    );
  }
}
```

---

## Step 7: ログアウト

```dart
await ref.read(willIdAuthProvider.notifier).logout();
// 認証状態は willIdAuthProvider が自動で unauthenticated に更新
// AuthGate がログイン画面への遷移を行う
```

---

## Step 8: Will ID 連携機能（オプション）

すでにアプリにログイン済みのユーザーが Will ID アカウントを連携する場合に使います。

```dart
// 連携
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
  try {
    await ref.read(willIdAuthProvider.notifier).linkWillId(result);
  } on AlreadyLinkedException {
    // すでに連携済み
  }
}

// 連携解除
try {
  await ref.read(willIdAuthProvider.notifier).unlinkWillId();
} on UnlinkPermissionException {
  // 連携解除が許可されていない
}

// ステータス更新
await ref.read(willIdAuthProvider.notifier).refreshWillIdStatus();
```

---

## トラブルシューティング

導入時によく発生する問題については [troubleshooting.md](troubleshooting.md) を参照してください。

---

## アプリ別チェックリスト

### KIRAQ

- [ ] `clientId` = `kiraq-production-client-id`（Will IDチームに確認）
- [ ] `redirectUri` = `kiraq://auth/callback`
- [ ] iOS `Podfile` の `platform :ios, '11.0'` 以上を確認
- [ ] iOS `Info.plist` に `kiraq` スキームを `CFBundleURLTypes` に追加
- [ ] Android `build.gradle` の `minSdkVersion 19` 以上を確認
- [ ] Android `AndroidManifest.xml` に `INTERNET` パーミッションを確認
- [ ] `flutter pub get` 実行済み

### tsumreco

- [ ] `clientId` = `tsumreco-production-client-id`（Will IDチームに確認）
- [ ] `redirectUri` = `tsumreco://auth/callback`
- [ ] iOS `Podfile` の `platform :ios, '11.0'` 以上を確認
- [ ] iOS `Info.plist` に `tsumreco` スキームを `CFBundleURLTypes` に追加
- [ ] Android `build.gradle` の `minSdkVersion 19` 以上を確認
- [ ] Android `AndroidManifest.xml` に `INTERNET` パーミッションを確認
- [ ] `flutter pub get` 実行済み

### conan_tcg

- [ ] `clientId` = `conan-tcg-production-client-id`（Will IDチームに確認）
- [ ] `redirectUri` = `conantcg://auth/callback`
- [ ] iOS `Podfile` の `platform :ios, '11.0'` 以上を確認
- [ ] iOS `Info.plist` に `conantcg` スキームを `CFBundleURLTypes` に追加
- [ ] Android `build.gradle` の `minSdkVersion 19` 以上を確認
- [ ] Android `AndroidManifest.xml` に `INTERNET` パーミッションを確認
- [ ] `flutter pub get` 実行済み
