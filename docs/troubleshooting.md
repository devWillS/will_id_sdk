# トラブルシューティング

will_id_sdk 導入時・運用時によく発生する問題と対処法をまとめています。

---

## AuthException 別の対処法

### AuthCancelledException

**症状:** ログインボタンを押してブラウザが開いたが、何もせず戻ってきた。

**原因:** ユーザーがブラウザを閉じた、または端末の戻るボタンを押した。

**対処:** ユーザー操作によるキャンセルのため、エラー表示は不要です。ログインボタンを再表示するだけで十分です。

```dart
on AuthCancelledException {
  // 何もしない。UIはログインボタンを再表示する。
}
```

---

### AuthServerException

**症状:** ログイン後にエラーが返ってきた。`error` フィールドにコードが入っている。

#### `error: "access_denied"`

**原因:** ユーザーが権限付与を拒否した、またはアカウントがブロックされている。

**対処:** 「ログインが拒否されました」をユーザーに表示します。

#### `error: "invalid_client"`

**原因:** `clientId` が正しくない。

**対処:** `WillIdConfig` の `clientId` を確認し、Will IDチームから発行された値と一致しているか確認します。

#### `error: "redirect_uri_mismatch"`

**原因:** `redirectUri` が Will ID側に登録されているものと一致しない。

**対処:**
1. `WillIdConfig.redirectUri` の値を確認する
2. Will IDチームに登録されている `redirectUri` を問い合わせる
3. 大文字小文字・スラッシュの有無まで完全一致させる

#### `error: "temporarily_unavailable"`

**原因:** 認証サーバーが一時的に利用不可。

**対処:** 「しばらく待ってから再試行してください」を表示し、リトライを促します。

---

### TokenExchangeException

**症状:** ブラウザでのログインは完了したが、`login()` がエラーで終わった。

**原因候補:**
- ネットワーク接続が切れた
- `statusCode: 400` — `code_verifier` が正しく渡されていない（SDKのバグ）
- `statusCode: 401` — クライアントIDが無効
- `statusCode: 500` — 認証サーバー側の問題

**対処:**
- ネットワーク接続を確認する
- `statusCode` をログに記録して Will IDチームに報告する
- 時間をおいて再試行する

---

### TokenRefreshException

**症状:** しばらく使っていたアプリが突然ログアウト状態になった。

**原因候補:**
- リフレッシュトークンの有効期限が切れた（Will ID側の設定による）
- ユーザーがWill IDのWebサイトで他のデバイスのセッションを無効化した
- `statusCode: 400` — リフレッシュトークンが使い回し不可（Token Rotation）

**対処:** `restoreSession()` が `null` を返す → `authStateProvider` がログイン画面に誘導します。ユーザーに再ログインを促してください。

---

### NoSessionException

**症状:** ログイン済みのはずなのにAPIが `NoSessionException` をスローする。

**原因候補:**
- アプリを削除して再インストールした（キーチェーンはクリアされる場合がある）
- `logout()` を明示的に呼んだ後にAPIを呼び出した
- `TokenRefreshException` 後にセッションがクリアされた

**対処:** `authStateProvider` を監視して、`null` になったらログイン画面に誘導します。APIを直接呼ぶ場合は `NoSessionException` を適切にキャッチしてください。

---

### LaunchUrlException

**症状:** ログインボタンを押してもブラウザが開かない。

**原因候補（iOS）:**
- シミュレーターでブラウザが設定されていない
- `url_launcher` の設定が不足している

**原因候補（Android）:**
- デフォルトブラウザが設定されていない
- `android.permission.INTERNET` がない

**対処:**

iOS `Info.plist` に `LSApplicationQueriesSchemes` を追加：

```xml
<key>LSApplicationQueriesSchemes</key>
<array>
  <string>https</string>
</array>
```

Android `AndroidManifest.xml` にパーミッションを確認：

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

---

### PkceException

**症状:** ログインフロー中に「stateが一致しません」エラーが出た。

**原因候補:**
- アプリが複数のログインフローを同時に開始している（`login()` を二重に呼んだ）
- ディープリンクハンドラーが別のURIを `handleRedirect` に渡している
- 稀なケースで CSRF 攻撃

**対処:**
- ログインボタンを押したらすぐに無効化して二重タップを防ぐ
- `handleRedirect` に渡す前に `redirectUri` のスキームを確認する

```dart
void _handleUri(Uri uri) {
  // 自分のアプリへのリダイレクトだけを処理する
  if (uri.scheme == 'yourapp' && uri.host == 'auth') {
    ref.read(willIdAuthClientProvider).handleRedirect(uri);
  }
}
```

---

### StorageException

**症状:** アプリ起動時やログアウト時にクラッシュする。

**原因候補（iOS）:**
- Keychain へのアクセス権限がない
- バックグラウンド起動時にKeychainにアクセスしようとしている

**原因候補（Android）:**
- EncryptedSharedPreferences の初期化に失敗している（古いAndroidバージョン）

**対処（iOS）:**

デバイスがロック解除されるまでKeychainにアクセスできない場合があります。`first_unlock` アクセシビリティを使用しているため、初回ロック解除後はアクセス可能です。バックグラウンドタスクでSDKを使う場合は注意してください。

**対処（Android）:**

Android API 23未満のデバイスはサポート対象外です。`minSdkVersion 23` をConfirmし。確認します。

---

## バックエンド仲介型フロー（BackendAuthClient）の問題

### TokenExchangeException: バックエンドへの認証に失敗

**症状:** `loginWithCode()` が `TokenExchangeException` をスローする。

#### `statusCode: 401`

**原因候補:**
- 認可コードが無効または期限切れ
- バックエンドのWill ID設定（issuer, client_id）が不一致

**対処:**
- 認可コード取得からバックエンド送信までの時間が長すぎないか確認（通常数分以内）
- バックエンドの `WILLID_ISSUER` / `WILLID_CLIENT_ID` と SDK の `WillIdConfig` が一致しているか確認

#### `statusCode: 409`

**原因候補:**
- Will IDが別のアカウントにすでに紐付いている

**対処:** バックエンドのレスポンスメッセージを確認し、ユーザーに適切なメッセージを表示する。

#### `statusCode: 422`

**原因候補:**
- リクエストボディのバリデーションエラー
- 必須パラメータ（code, code_verifier等）が欠けている

**対処:** `extraBody` の内容を確認する。SDK は `code`, `code_verifier`, `redirect_uri`, `client_id`, `issuer` を自動送信します。

#### `statusCode: 500`

**原因候補:**
- バックエンドの内部エラー（JWKS取得失敗、DB接続エラー等）

**対処:** バックエンドのログを確認する。

---

### AppSession が復元されない

**症状:** アプリ再起動後に `appSessionProvider` が `null` を返す。

**原因候補:**
- `backendAuthClientProvider` が override されていない（デフォルトは `null`）
- セキュアストレージがクリアされた（アプリ再インストール等）

**対処:**
- `ProviderScope.overrides` に `backendAuthClientProvider` が含まれているか確認
- `flutter_secure_storage` のプラットフォーム設定を確認

---

### WebView で認可画面が表示されない

**症状:** `buildAuthorizeRequest()` の URL を WebView で開いても白い画面が表示される。

**原因候補:**
- WebView が JavaScript を無効にしている
- `authBaseUrl` または `authorizePath` が正しくない

**対処:**
- WebView で `javaScriptMode: JavaScriptMode.unrestricted` を設定する
- `request.url` をログに出力し、ブラウザで直接開いて動作確認する

---

## プラットフォーム固有の問題

### iOS: カスタムURLスキームが受け取れない

**症状:** ブラウザでログインしたのにアプリに戻ってこない。

**チェックリスト:**

1. `Info.plist` に `CFBundleURLTypes` が正しく設定されているか確認

```xml
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>yourapp</string>  <!-- スキーム名のみ（://は不要）-->
    </array>
  </dict>
</array>
```

2. `redirectUri` のスキームと `Info.plist` のスキームが一致しているか確認

```dart
// redirectUri: 'kiraq://auth/callback'
// Info.plist スキーム: 'kiraq'  ← 一致させる
```

3. `uni_links` の iOS 設定を確認（`AppDelegate.swift` or `AppDelegate.m` でのハンドリング）

---

### Android: ディープリンクが複数回発火する

**症状:** `handleRedirect` が2回呼ばれてエラーになる。

**原因:** `AndroidManifest.xml` の `launchMode` が `standard` で、Activityが二重に起動している。

**対処:** `MainActivity` の `launchMode` を `singleTop` に設定します。

```xml
<activity
  android:name=".MainActivity"
  android:launchMode="singleTop"
  ...>
```

---

### Android: `flutter_secure_storage` が `MissingPluginException` をスローする

**症状:** Android実行時に `MissingPluginException (No implementation found for method...)` が出る。

**対処:** `flutter pub get` を再実行し、`flutter clean && flutter run` でビルドキャッシュをクリアします。

```bash
flutter clean
flutter pub get
flutter run
```

---

## デバッグ方法

### SDK設定の確認

exampleアプリのログイン画面には SDK設定のデバッグパネルがあります。clientId・redirectUri・authBaseUrl・scopesが期待通りに設定されているか確認できます。

### トークン情報の確認

exampleアプリのホーム画面「トークン情報（デバッグ）」カードで以下を確認できます：

- `isExpired` の値（有効/期限切れ）
- `expires_in`（有効期限秒数）
- `issued_at`（取得日時）
- `refreshToken` の有無
- `accessToken` の先頭20文字

### ログ出力

開発中は `flutter logs` でデバイスログを確認します。SDK内では意図的にログを出力していないため、必要に応じてアプリ側でログを追加してください。

```dart
try {
  await authClient.login();
} on AuthException catch (e) {
  debugPrint('[WillID] AuthException: ${e.runtimeType} - ${e.message}');
  rethrow;
}
```

### `authStateProvider` のデバッグ

```dart
// 一時的にウィジェットを追加して現在の状態を確認
ref.listen(authStateProvider, (_, next) {
  debugPrint('[WillID] authState: $next');
});
```

---

## Will IDチームへの問い合わせ時に必要な情報

問題が解決しない場合は以下の情報を添えてください：

- エラーの種類（`AuthException` のサブクラス名と `message`）
- `statusCode`（`TokenExchangeException` / `TokenRefreshException` / `ApiException` の場合）
- プラットフォーム（iOS / Android）とOSバージョン
- `WillIdConfig.clientId`（クライアントシークレットは不要）
- 再現手順
