// SDK 本体と同じく、利用側アプリが material_ui に移るまでは
// flutter/material を使う（理由は lib/src/auth/will_id_webview.dart を参照）。
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:will_id_sdk/will_id_sdk.dart';

import '../config/example_config.dart';
import '../config/example_providers.dart';

/// ログイン画面
///
/// Will ID WebView を使ったログインフロー。
/// - 「Will ID でログイン」ボタン → WillIdWebView に遷移
/// - 認可完了後に loginWithWillIdResult() を呼び出し
/// - エラー時はエラーメッセージを表示してログイン画面に戻る
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _isLoading = false;

  Future<void> _loginWithWebView() async {
    final willIdConfig = ref.read(exampleWillIdConfigProvider);
    if (willIdConfig == null) {
      _showError('SDK未設定です。設定画面から設定してください。');
      return;
    }

    final backendClient = ref.read(exampleBackendAuthClientProvider);
    if (backendClient == null) {
      _showError('バックエンドが未設定です。設定画面からバックエンド URL を設定してください。');
      return;
    }

    setState(() => _isLoading = true);

    WillIdAuthResult? result;
    try {
      result = await Navigator.push<WillIdAuthResult>(
        context,
        MaterialPageRoute(
          builder: (_) => WillIdWebView(
            config: willIdConfig,
            onResult: (r) => Navigator.pop(context, r),
            onError: (error) {
              Navigator.pop(context);
              _showError('認証エラー: $error');
            },
            onCancel: () => Navigator.pop(context),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }

    if (result == null || !mounted) return;

    setState(() => _isLoading = true);
    try {
      await ref
          .read(willIdAuthProvider.notifier)
          .loginWithWillIdResult(result);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authAsync = ref.watch(willIdAuthProvider);
    final errorMessage = authAsync.whenOrNull(
      data: (state) => state.error?.message,
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: '設定',
            onPressed: () => Navigator.pushNamed(context, '/settings'),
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

              FilledButton.icon(
                onPressed: _isLoading ? null : _loginWithWebView,
                icon: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.login),
                label:
                    Text(_isLoading ? 'ログイン中...' : 'Will ID でログイン'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),

              if (errorMessage != null) ...[
                const SizedBox(height: 16),
                _ErrorCard(message: errorMessage),
              ],

              const SizedBox(height: 32),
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
    final backendClient = ref.watch(exampleBackendAuthClientProvider);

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
                value:
                    '${config.authBaseUrl}${config.authorizeEndpointPath}',
              ),
              _InfoRow(
                label: 'Backend',
                value: backendClient != null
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
