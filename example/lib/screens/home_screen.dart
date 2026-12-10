// SDK 本体と同じく、利用側アプリが material_ui に移るまでは
// flutter/material を使う（理由は lib/src/auth/will_id_webview.dart を参照）。
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:will_id_sdk/will_id_sdk.dart';

import '../config/example_providers.dart';

/// ホーム画面（ログイン後）
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Will ID Example'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: '設定',
            onPressed: () => Navigator.pushNamed(context, '/settings'),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'ログアウト',
            onPressed: () => _logout(context, ref),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          _AuthStatusCard(),
          SizedBox(height: 12),
          _SessionInfoCard(),
          SizedBox(height: 12),
          _WillIdLinkCard(),
        ],
      ),
    );
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ログアウト'),
        content: const Text('ログアウトしますか？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ログアウト'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    await ref.read(willIdAuthProvider.notifier).logout();
  }
}

/// 認証状態カード
class _AuthStatusCard extends ConsumerWidget {
  const _AuthStatusCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(willIdAuthProvider);
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('認証状態', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            authAsync.when(
              loading: () => const Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 8),
                  Text('読み込み中...'),
                ],
              ),
              error: (e, _) => _StatusChip(
                label: 'エラー: $e',
                color: Colors.red,
                icon: Icons.error_outline,
              ),
              data: (state) => _StatusChip(
                label: state.status == WillIdAuthStatus.authenticated
                    ? 'ログイン済み'
                    : '未ログイン',
                color: state.status == WillIdAuthStatus.authenticated
                    ? Colors.green
                    : Colors.orange,
                icon: state.status == WillIdAuthStatus.authenticated
                    ? Icons.check_circle_outline
                    : Icons.warning_amber_outlined,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.color,
    required this.icon,
  });
  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}

/// セッション情報カード
class _SessionInfoCard extends ConsumerWidget {
  const _SessionInfoCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(currentSessionProvider);
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('セッション情報', style: theme.textTheme.titleSmall),
            const SizedBox(height: 12),
            if (session == null)
              const Text('セッションなし')
            else ...[
              _DataRow(
                label: 'Token',
                value: session.token.length > 20
                    ? '${session.token.substring(0, 20)}...'
                    : session.token,
                mono: true,
              ),
              _DataRow(label: 'Type', value: session.tokenType),
              if (session.user != null) ...[
                const SizedBox(height: 8),
                Text('ユーザー情報:', style: theme.textTheme.labelSmall),
                ...session.user!.entries.take(5).map(
                      (e) => _DataRow(
                        label: e.key,
                        value: e.value.toString(),
                      ),
                    ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// Will ID 連携状態カード
class _WillIdLinkCard extends ConsumerWidget {
  const _WillIdLinkCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(willIdAuthProvider);
    final willIdConfig = ref.watch(exampleWillIdConfigProvider);
    final theme = Theme.of(context);

    final session = authAsync.whenOrNull(data: (s) => s.session);
    final error = authAsync.whenOrNull(data: (s) => s.error);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Will ID 連携', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            if (session != null)
              _StatusChip(
                label: session.willIdLinked ? '連携済み' : '未連携',
                color: session.willIdLinked ? Colors.green : Colors.grey,
                icon: session.willIdLinked
                    ? Icons.link
                    : Icons.link_off,
              ),
            if (error != null) ...[
              const SizedBox(height: 8),
              Text(
                error.message,
                style: TextStyle(color: theme.colorScheme.error, fontSize: 12),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                if (willIdConfig != null && session != null && !session.willIdLinked)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _linkWillId(context, ref, willIdConfig),
                      icon: const Icon(Icons.link, size: 16),
                      label: const Text('Will ID を連携'),
                    ),
                  ),
                if (willIdConfig != null && session != null && session.willIdLinked) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _unlinkWillId(ref),
                      icon: const Icon(Icons.link_off, size: 16),
                      label: const Text('連携解除'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.refresh, size: 18),
                    tooltip: 'ステータス更新',
                    onPressed: () =>
                        ref.read(willIdAuthProvider.notifier).refreshWillIdStatus(),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _linkWillId(
    BuildContext context,
    WidgetRef ref,
    WillIdConfig config,
  ) async {
    final result = await Navigator.push<WillIdAuthResult>(
      context,
      MaterialPageRoute(
        builder: (_) => WillIdWebView(
          config: config,
          onResult: (r) => Navigator.pop(context, r),
          onError: (error) {
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('連携エラー: $error')),
            );
          },
          onCancel: () => Navigator.pop(context),
        ),
      ),
    );
    if (result == null) return;
    await ref.read(willIdAuthProvider.notifier).linkWillId(result);
  }

  Future<void> _unlinkWillId(WidgetRef ref) async {
    await ref.read(willIdAuthProvider.notifier).unlinkWillId();
  }
}

class _DataRow extends StatelessWidget {
  const _DataRow({
    required this.label,
    required this.value,
    this.mono = false,
  });
  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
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
                fontFamily: mono ? 'monospace' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
