import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/example_config.dart';

/// SDK設定画面
///
/// clientId, redirectUri, authBaseUrl 等を入力・保存できる。
/// 保存後はアプリを再起動するか、ホームに戻ると設定が反映される。
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _clientIdCtrl;
  late TextEditingController _redirectUriCtrl;
  late TextEditingController _authBaseUrlCtrl;
  late TextEditingController _authorizePathCtrl;
  late TextEditingController _apiBaseUrlCtrl;
  late TextEditingController _backendBaseUrlCtrl;
  late TextEditingController _callbackPathCtrl;
  late bool _useBackendFlow;

  bool _saved = false;

  @override
  void initState() {
    super.initState();
    final config = ref.read(exampleConfigProvider);
    _clientIdCtrl = TextEditingController(text: config.clientId);
    _redirectUriCtrl = TextEditingController(text: config.redirectUri);
    _authBaseUrlCtrl = TextEditingController(text: config.authBaseUrl);
    _authorizePathCtrl = TextEditingController(text: config.authorizePath);
    _apiBaseUrlCtrl = TextEditingController(text: config.apiBaseUrl);
    _backendBaseUrlCtrl = TextEditingController(text: config.backendBaseUrl);
    _callbackPathCtrl = TextEditingController(text: config.callbackPath);
    _useBackendFlow = config.useBackendFlow;
  }

  @override
  void dispose() {
    _clientIdCtrl.dispose();
    _redirectUriCtrl.dispose();
    _authBaseUrlCtrl.dispose();
    _authorizePathCtrl.dispose();
    _apiBaseUrlCtrl.dispose();
    _backendBaseUrlCtrl.dispose();
    _callbackPathCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final config = ExampleConfig(
      clientId: _clientIdCtrl.text.trim(),
      redirectUri: _redirectUriCtrl.text.trim(),
      authBaseUrl: _authBaseUrlCtrl.text.trim(),
      authorizePath: _authorizePathCtrl.text.trim(),
      apiBaseUrl: _apiBaseUrlCtrl.text.trim(),
      backendBaseUrl: _backendBaseUrlCtrl.text.trim(),
      callbackPath: _callbackPathCtrl.text.trim(),
      useBackendFlow: _useBackendFlow,
    );

    await ref.read(exampleConfigProvider.notifier).update(config);
    setState(() => _saved = true);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('設定を保存しました。戻って反映してください。'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _reset() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('設定をリセット'),
        content: const Text('すべての設定を初期値に戻しますか？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('リセット'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    await ref.read(exampleConfigProvider.notifier).reset();
    final config = ref.read(exampleConfigProvider);
    setState(() {
      _clientIdCtrl.text = config.clientId;
      _redirectUriCtrl.text = config.redirectUri;
      _authBaseUrlCtrl.text = config.authBaseUrl;
      _authorizePathCtrl.text = config.authorizePath;
      _apiBaseUrlCtrl.text = config.apiBaseUrl;
      _backendBaseUrlCtrl.text = config.backendBaseUrl;
      _callbackPathCtrl.text = config.callbackPath;
      _useBackendFlow = config.useBackendFlow;
      _saved = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('SDK設定'),
        actions: [
          TextButton(
            onPressed: _reset,
            child: const Text('リセット'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // === OAuth2 基本設定 ===
            _SectionHeader(title: 'OAuth2 基本設定'),
            const SizedBox(height: 8),
            _RequiredField(
              controller: _clientIdCtrl,
              label: 'Client ID',
              hint: 'Will IDから発行されたクライアントID',
            ),
            const SizedBox(height: 12),
            _RequiredField(
              controller: _redirectUriCtrl,
              label: 'Redirect URI',
              hint: 'yourapp://auth/callback',
            ),
            const SizedBox(height: 24),

            // === サーバー設定 ===
            _SectionHeader(title: 'Will ID サーバー設定'),
            const SizedBox(height: 8),
            _OptionalField(
              controller: _authBaseUrlCtrl,
              label: 'Auth Base URL',
              hint: 'https://devwill.net',
            ),
            const SizedBox(height: 12),
            _OptionalField(
              controller: _authorizePathCtrl,
              label: 'Authorize Path',
              hint: '/oauth/authorize',
            ),
            const SizedBox(height: 12),
            _OptionalField(
              controller: _apiBaseUrlCtrl,
              label: 'API Base URL',
              hint: 'https://api.devwill.net',
            ),
            const SizedBox(height: 24),

            // === バックエンド仲介型フロー ===
            _SectionHeader(title: 'バックエンド仲介型フロー'),
            const SizedBox(height: 8),
            SwitchListTile(
              title: const Text('バックエンド仲介型フローを使用'),
              subtitle: const Text('自社バックエンド経由でアプリトークンを取得'),
              value: _useBackendFlow,
              onChanged: (value) => setState(() => _useBackendFlow = value),
              contentPadding: EdgeInsets.zero,
            ),
            if (_useBackendFlow) ...[
              const SizedBox(height: 12),
              _OptionalField(
                controller: _backendBaseUrlCtrl,
                label: 'Backend Base URL',
                hint: 'https://api.myapp.com',
              ),
              const SizedBox(height: 12),
              _OptionalField(
                controller: _callbackPathCtrl,
                label: 'Callback Path',
                hint: '/api/auth/willid/callback',
              ),
            ],
            const SizedBox(height: 32),

            // === 保存ボタン ===
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: const Text('設定を保存'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),

            if (_saved) ...[
              const SizedBox(height: 12),
              Card(
                color: theme.colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          color: theme.colorScheme.onPrimaryContainer),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '設定が保存されました。戻るボタンで反映されます。',
                          style: TextStyle(
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
    );
  }
}

class _RequiredField extends StatelessWidget {
  const _RequiredField({
    required this.controller,
    required this.label,
    required this.hint,
  });
  final TextEditingController controller;
  final String label;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: '$label *',
        hintText: hint,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      validator: (value) =>
          (value == null || value.trim().isEmpty) ? '$label は必須です' : null,
    );
  }
}

class _OptionalField extends StatelessWidget {
  const _OptionalField({
    required this.controller,
    required this.label,
    required this.hint,
  });
  final TextEditingController controller;
  final String label;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
    );
  }
}
