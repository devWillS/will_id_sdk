import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:will_id_sdk/will_id_sdk.dart';

import '../config/example_providers.dart';
import 'settings_screen.dart';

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
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'ログアウト',
            onPressed: () => _logout(context, ref),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(exampleCurrentUserProvider);
          ref.invalidate(exampleSupporterStatusProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            _AuthStatusCard(),
            SizedBox(height: 12),
            _UserInfoCard(),
            SizedBox(height: 12),
            _SupporterStatusCard(),
            SizedBox(height: 12),
            _TokenInfoCard(),
          ],
        ),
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

    // 直接フロー
    final authClient = ref.read(exampleAuthClientProvider);
    if (authClient != null) {
      await authClient.logout();
      ref.invalidate(exampleAuthStateProvider);
    }

    // バックエンド仲介型フロー
    final backendAuth = ref.read(exampleBackendAuthClientProvider);
    if (backendAuth != null) {
      await backendAuth.logout();
      ref.invalidate(exampleAppSessionProvider);
    }
  }
}

/// 認証状態カード
class _AuthStatusCard extends ConsumerWidget {
  const _AuthStatusCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(exampleAuthStateProvider);
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('認証状態', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            authState.when(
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
                label:
                    'エラー: ${e is AuthException ? e.message : e.toString()}',
                color: Colors.red,
                icon: Icons.error_outline,
              ),
              data: (token) => token != null
                  ? const _StatusChip(
                      label: 'ログイン済み',
                      color: Colors.green,
                      icon: Icons.check_circle_outline,
                    )
                  : const _StatusChip(
                      label: '未ログイン',
                      color: Colors.orange,
                      icon: Icons.warning_amber_outlined,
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

/// ユーザー情報カード
class _UserInfoCard extends ConsumerWidget {
  const _UserInfoCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(exampleCurrentUserProvider);
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('ユーザー情報', style: theme.textTheme.titleSmall),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.refresh, size: 18),
                  onPressed: () => ref.invalidate(exampleCurrentUserProvider),
                  tooltip: '更新',
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 12),
            userAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => _ErrorText(e),
              data: (user) => user == null
                  ? const Text('ユーザー情報なし')
                  : _UserInfoContent(user: user),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserInfoContent extends StatelessWidget {
  const _UserInfoContent({required this.user});
  final WillIdUser user;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 32,
          backgroundImage:
              user.picture != null ? NetworkImage(user.picture!) : null,
          child: user.picture == null
              ? Text(
                  (user.name ?? user.email ?? '?')[0].toUpperCase(),
                  style: const TextStyle(fontSize: 24),
                )
              : null,
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (user.name != null)
                _DataRow(label: '名前', value: user.name!, bold: true),
              if (user.nickname != null)
                _DataRow(label: 'ニックネーム', value: user.nickname!),
              _DataRow(
                label: 'メール',
                value: user.email ?? '(未設定)',
                trailing: user.emailVerified
                    ? const Tooltip(
                        message: '確認済み',
                        child:
                            Icon(Icons.verified, size: 14, color: Colors.green),
                      )
                    : null,
              ),
              _DataRow(label: 'Sub', value: user.sub, mono: true),
            ],
          ),
        ),
      ],
    );
  }
}

/// サポーターステータスカード
class _SupporterStatusCard extends ConsumerWidget {
  const _SupporterStatusCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(exampleSupporterStatusProvider);
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('サポーターステータス', style: theme.textTheme.titleSmall),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.refresh, size: 18),
                  onPressed: () =>
                      ref.invalidate(exampleSupporterStatusProvider),
                  tooltip: '更新',
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 12),
            statusAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => _ErrorText(e),
              data: (status) => status == null
                  ? const Text('取得できませんでした')
                  : _SupporterStatusContent(status: status),
            ),
          ],
        ),
      ),
    );
  }
}

class _SupporterStatusContent extends StatelessWidget {
  const _SupporterStatusContent({required this.status});
  final SupporterStatus status;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              status.isSupporter ? Icons.star : Icons.star_border,
              color: status.isSupporter ? Colors.amber : Colors.grey,
              size: 20,
            ),
            const SizedBox(width: 6),
            Text(
              status.isSupporter ? 'サポーター会員' : '一般会員',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: status.isSupporter ? Colors.amber.shade700 : null,
              ),
            ),
          ],
        ),
        if (status.planName != null) ...[
          const SizedBox(height: 6),
          _DataRow(label: 'プラン', value: status.planName!),
        ],
        if (status.startedAt != null) ...[
          const SizedBox(height: 4),
          _DataRow(label: '開始日', value: _formatDate(status.startedAt!)),
        ],
        if (status.expiresAt != null) ...[
          const SizedBox(height: 4),
          _DataRow(label: '終了日', value: _formatDate(status.expiresAt!)),
        ],
      ],
    );
  }

  String _formatDate(DateTime dt) =>
      '${dt.year}/${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')}';
}

/// トークン情報カード（デバッグ用）
class _TokenInfoCard extends ConsumerWidget {
  const _TokenInfoCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(exampleAuthStateProvider);
    final theme = Theme.of(context);

    return Card(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('トークン情報 (デバッグ)', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            authState.whenData((token) {
              if (token == null) return const Text('トークンなし');
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DataRow(
                    label: '有効期限',
                    value: token.isExpired ? '期限切れ' : '有効',
                    valueColor: token.isExpired ? Colors.red : Colors.green,
                  ),
                  if (token.expiresIn != null)
                    _DataRow(
                        label: 'expires_in', value: '${token.expiresIn}秒'),
                  if (token.issuedAt != null)
                    _DataRow(
                      label: '取得日時',
                      value: token.issuedAt!
                          .toLocal()
                          .toString()
                          .substring(0, 19),
                    ),
                  _DataRow(
                    label: 'refresh',
                    value: token.refreshToken != null ? 'あり' : 'なし',
                  ),
                  const SizedBox(height: 6),
                  Text('Access Token (先頭20文字):',
                      style: theme.textTheme.labelSmall),
                  Text(
                    token.accessToken.length > 20
                        ? '${token.accessToken.substring(0, 20)}...'
                        : token.accessToken,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(fontFamily: 'monospace'),
                  ),
                ],
              );
            }).value ??
                const SizedBox.shrink(),
          ],
        ),
      ),
    );
  }
}

class _DataRow extends StatelessWidget {
  const _DataRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.mono = false,
    this.valueColor,
    this.trailing,
  });
  final String label;
  final String value;
  final bool bold;
  final bool mono;
  final Color? valueColor;
  final Widget? trailing;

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
                fontWeight: bold ? FontWeight.bold : null,
                fontFamily: mono ? 'monospace' : null,
                color: valueColor,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.error);
  final Object error;

  @override
  Widget build(BuildContext context) {
    final message = error is AuthException
        ? (error as AuthException).message
        : error.toString();
    return Row(
      children: [
        Icon(Icons.error_outline,
            size: 16, color: Theme.of(context).colorScheme.error),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            message,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      ],
    );
  }
}
