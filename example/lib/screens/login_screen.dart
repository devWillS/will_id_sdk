import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:will_id_sdk/will_id_sdk.dart';

import '../config/example_config.dart';
import '../config/example_providers.dart';
import 'settings_screen.dart';

/// ログイン画面
///
/// 3つのフローを試せるデモ:
/// 1. 外部ブラウザフロー（login()）
/// 2. カスタムフロー（buildAuthorizeRequest() + exchangeAuthCode()）
/// 3. バックエンド仲介型フロー（buildAuthorizeRequest() + loginWithCode()）
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _isLoading = false;
  String? _errorMessage;

  /// フロー1: 外部ブラウザで認証
  Future<void> _loginWithBrowser() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final authClient = ref.read(exampleAuthClientProvider);
      if (authClient == null) {
        setState(() => _errorMessage = 'SDK未設定です。設定画面から設定してください。');
        return;
      }
      await authClient.login();
      ref.invalidate(exampleAuthStateProvider);
    } on AuthCancelledException {
      setState(() => _errorMessage = 'ログインがキャンセルされました');
    } on AuthServerException catch (e) {
      setState(() => _errorMessage = 'サーバーエラー: ${e.message}');
    } on LaunchUrlException catch (e) {
      setState(() => _errorMessage = 'ブラウザを開けませんでした: ${e.message}');
    } on AuthException catch (e) {
      setState(() => _errorMessage = e.message);
    } catch (e) {
      setState(() => _errorMessage = '予期しないエラー: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// フロー2: buildAuthorizeRequest() のデモ（URLをクリップボードにコピー）
  void _showAuthorizeRequest() {
    final authClient = ref.read(exampleAuthClientProvider);
    if (authClient == null) return;
    final request = authClient.buildAuthorizeRequest();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('認可リクエスト'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'buildAuthorizeRequest() が生成した認可URL:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              SelectableText(
                request.url.toString(),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
              ),
              const SizedBox(height: 16),
              Text('codeVerifier: ${request.codeVerifier.substring(0, 20)}...'),
              Text('state: ${request.state.substring(0, 20)}...'),
              const SizedBox(height: 16),
              const Text(
                'WebViewでこのURLを開き、リダイレクトからcodeを取得して '
                'exchangeAuthCode() または loginWithCode() に渡します。',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: request.url.toString()));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('URLをコピーしました')),
              );
              Navigator.pop(context);
            },
            child: const Text('URLをコピー'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('閉じる'),
          ),
        ],
      ),
    );
  }

  /// フロー3: バックエンド仲介型のデモ表示
  void _showBackendFlowInfo() {
    final backendAuth = ref.read(exampleBackendAuthClientProvider);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('バックエンド仲介型フロー'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (backendAuth == null) ...[
                const Text(
                  'バックエンド仲介型フローが未設定です。\n'
                  '設定画面で「バックエンド仲介型フローを使用」を\n'
                  'ONにし、Backend Base URLを設定してください。',
                  style: TextStyle(color: Colors.orange),
                ),
              ] else ...[
                const Text('バックエンド仲介型フローの手順:'),
                const SizedBox(height: 8),
                const Text('1. buildAuthorizeRequest() で認可URLを取得'),
                const Text('2. WebViewで認可URLを開く'),
                const Text('3. リダイレクトからcodeを取得'),
                const Text('4. backendAuth.loginWithCode() でバックエンドに送信'),
                const Text('5. AppSession（Sanctumトークン等）を取得'),
                const SizedBox(height: 16),
                const Text(
                  '実際のWebViewフローは integration_guide.md の\n'
                  'Step 11 を参照してください。',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('閉じる'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: '設定',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ロゴ・タイトル
              Icon(
                Icons.account_circle_outlined,
                size: 80,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 24),
              Text(
                'Will ID',
                style: theme.textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'SDK Example App',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),

              // フロー1: 外部ブラウザ
              FilledButton.icon(
                onPressed: _isLoading ? null : _loginWithBrowser,
                icon: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.login),
                label: Text(
                    _isLoading ? 'ログイン中...' : 'Will IDでログイン（外部ブラウザ）'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
              const SizedBox(height: 12),

              // フロー2: カスタムフロー（認可URL確認）
              OutlinedButton.icon(
                onPressed: _isLoading ? null : _showAuthorizeRequest,
                icon: const Icon(Icons.link),
                label: const Text('認可URLを確認（カスタムフロー）'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
              const SizedBox(height: 12),

              // フロー3: バックエンド仲介型
              OutlinedButton.icon(
                onPressed: _isLoading ? null : _showBackendFlowInfo,
                icon: const Icon(Icons.dns_outlined),
                label: const Text('バックエンド仲介型フロー情報'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),

              const SizedBox(height: 16),

              // エラー表示
              if (_errorMessage != null) _ErrorCard(message: _errorMessage!),

              const SizedBox(height: 32),

              // 設定情報（デバッグ用）
              const _ConfigInfoCard(),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(
              Icons.error_outline,
              color: Theme.of(context).colorScheme.onErrorContainer,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfigInfoCard extends ConsumerWidget {
  const _ConfigInfoCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final config = ref.watch(exampleConfigProvider);
    final backendAuth = ref.watch(exampleBackendAuthClientProvider);

    return Card(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SDK設定 (デバッグ情報)',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            if (config.isConfigured) ...[
              _InfoRow(label: 'Client ID', value: config.clientId),
              _InfoRow(label: 'Redirect URI', value: config.redirectUri),
              _InfoRow(
                  label: 'Auth URL',
                  value: '${config.authBaseUrl}${config.authorizePath}'),
              _InfoRow(
                label: 'Backend',
                value: backendAuth != null
                    ? '${config.backendBaseUrl}${config.callbackPath}'
                    : '未設定',
              ),
            ] else
              const Text('SDK未設定 — 設定画面から設定してください'),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
