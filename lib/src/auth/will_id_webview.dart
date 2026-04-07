import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../models/will_id_auth_result.dart';
import '../models/will_id_config.dart';

/// Will ID OAuth2 認証用 InAppWebView ウィジェット
///
/// tcg_verse の `WillIdLoginView` を参考に SDK 用として実装。
/// 認可URLを InAppWebView で開き、リダイレクト URI をインターセプトして
/// 認可コードを取得する。
///
/// ## 使用例
/// ```dart
/// final result = await Navigator.push<WillIdAuthResult>(
///   context,
///   MaterialPageRoute(
///     builder: (_) => WillIdWebView(
///       config: config,
///       onResult: (result) => Navigator.pop(context, result),
///       onError: (error) => Navigator.pop(context),
///       onCancel: () => Navigator.pop(context),
///     ),
///   ),
/// );
/// ```
class WillIdWebView extends StatefulWidget {
  const WillIdWebView({
    super.key,
    required this.config,
    required this.onResult,
    required this.onError,
    required this.onCancel,
    this.prompt,
    this.timeout = const Duration(seconds: 120),
  });

  /// Will ID SDK 設定
  final WillIdConfig config;

  /// 認可成功コールバック
  final void Function(WillIdAuthResult result) onResult;

  /// エラーコールバック（エラーコード文字列を受け取る）
  final void Function(String error) onError;

  /// ユーザーキャンセルコールバック
  final VoidCallback onCancel;

  /// OAuth2 prompt パラメータ（例: 'login', 'signup', 'consent'）
  final String? prompt;

  /// 認可ページのタイムアウト時間（デフォルト: 120秒）
  final Duration timeout;

  @override
  State<WillIdWebView> createState() => _WillIdWebViewState();
}

class _WillIdWebViewState extends State<WillIdWebView>
    with WidgetsBindingObserver {
  // PKCE パラメータ（RFC 7636 準拠）
  late final String _codeVerifier;
  late final String _codeChallenge;
  late final String _state;
  late final Uri _authorizeUri;

  InAppWebViewController? _webViewController;
  bool _isLoading = true;
  bool _handled = false;
  bool _hasNetworkError = false;
  Timer? _timeoutTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // PKCE パラメータ生成
    _codeVerifier = _generateCodeVerifier();
    _codeChallenge = _generateCodeChallenge(_codeVerifier);
    _state = _generateState();

    _authorizeUri = _buildAuthorizeUri();

    // タイムアウトタイマー設定
    _timeoutTimer = Timer(widget.timeout, () {
      if (!_handled) {
        widget.onError('authorization_timeout');
      }
    });
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    _webViewController?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _webViewController?.pauseTimers();
    } else if (state == AppLifecycleState.resumed) {
      _webViewController?.resumeTimers();
    }
  }

  // ---------------------------------------------------------------------------
  // URI 構築
  // ---------------------------------------------------------------------------

  Uri _buildAuthorizeUri() {
    final config = widget.config;
    final params = <String, String>{
      'client_id': config.clientId,
      'redirect_uri': config.redirectUri,
      'response_type': 'code',
      'scope': config.scopes.join(' '),
      'code_challenge': _codeChallenge,
      'code_challenge_method': 'S256',
      'state': _state,
      if (widget.prompt != null) 'prompt': widget.prompt!,
    };
    return Uri.parse(config.authorizeUrl).replace(queryParameters: params);
  }

  // ---------------------------------------------------------------------------
  // リダイレクト処理
  // ---------------------------------------------------------------------------

  void _handleCallbackUrl(String url) {
    if (_handled) return;

    // iOS は URL Scheme を小文字に正規化するため、大文字小文字を無視して比較
    final redirectUri = widget.config.redirectUri;
    if (!url.toLowerCase().startsWith(redirectUri.toLowerCase())) return;

    _handled = true;
    _timeoutTimer?.cancel();

    final uri = Uri.parse(url);
    final code = uri.queryParameters['code'];
    final returnedState = uri.queryParameters['state'];
    final error = uri.queryParameters['error'];

    if (error != null) {
      widget.onError(error);
      return;
    }

    // state 検証（CSRF 防止）
    if (returnedState != _state) {
      widget.onError('state_mismatch');
      return;
    }

    if (code == null || code.isEmpty) {
      widget.onError('no_code');
      return;
    }

    widget.onResult(
      WillIdAuthResult(
        code: code,
        codeVerifier: _codeVerifier,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // WebView 設定
  // ---------------------------------------------------------------------------

  InAppWebViewSettings _buildWebViewSettings() {
    final config = widget.config;
    return config.webViewCustomSettings ??
        InAppWebViewSettings(
          javaScriptEnabled: config.webViewJavaScriptEnabled,
          domStorageEnabled: true,
          useHybridComposition: true,
          thirdPartyCookiesEnabled: config.webViewCookieEnabled,
          useShouldOverrideUrlLoading: true,
          userAgent: config.webViewUserAgent,
        );
  }

  // ---------------------------------------------------------------------------
  // ビルド
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Will ID でログイン'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            _handled = true;
            _timeoutTimer?.cancel();
            widget.onCancel();
          },
        ),
      ),
      body: Stack(
        children: [
          if (_hasNetworkError)
            _NetworkErrorView(
              onRetry: () {
                setState(() {
                  _hasNetworkError = false;
                  _isLoading = true;
                  _handled = false;
                });
                _webViewController?.loadUrl(
                  urlRequest: URLRequest(
                    url: WebUri(_authorizeUri.toString()),
                  ),
                );
              },
            )
          else
            InAppWebView(
              initialUrlRequest: URLRequest(
                url: WebUri(_authorizeUri.toString()),
              ),
              initialSettings: _buildWebViewSettings(),
              onWebViewCreated: (controller) {
                _webViewController = controller;
              },
              onLoadStart: (controller, url) {
                // 302 リダイレクト先の URL をここでキャッチ（iOS 対応）
                if (url != null) {
                  _handleCallbackUrl(url.toString());
                }
              },
              shouldOverrideUrlLoading: (controller, navigationAction) async {
                final url =
                    navigationAction.request.url?.toString() ?? '';
                if (url
                    .toLowerCase()
                    .startsWith(
                        widget.config.redirectUri.toLowerCase())) {
                  _handleCallbackUrl(url);
                  return NavigationActionPolicy.CANCEL;
                }
                return NavigationActionPolicy.ALLOW;
              },
              onLoadStop: (controller, url) {
                if (_isLoading && mounted) {
                  setState(() => _isLoading = false);
                }
              },
              onReceivedError: (controller, request, error) {
                final url = request.url.toString();
                // コールバック URI へのナビゲーションはエラーとして報告されることがある
                if (!_handleCallbackUrlSilent(url) && mounted) {
                  setState(() {
                    _isLoading = false;
                    _hasNetworkError = true;
                  });
                }
              },
              onReceivedHttpError: (controller, request, errorResponse) {
                // HTTP エラーはローディングを止めるが画面はそのまま
                if (_isLoading && mounted) {
                  setState(() => _isLoading = false);
                }
              },
            ),
          if (_isLoading && !_hasNetworkError)
            const Center(
              child: CircularProgressIndicator(),
            ),
        ],
      ),
    );
  }

  /// コールバック URL を処理し、処理した場合 true を返す（エラー表示を抑制するため）
  bool _handleCallbackUrlSilent(String url) {
    if (url.toLowerCase().startsWith(
        widget.config.redirectUri.toLowerCase())) {
      _handleCallbackUrl(url);
      return true;
    }
    return false;
  }

  // ---------------------------------------------------------------------------
  // PKCE ヘルパー（RFC 7636 準拠）
  // ---------------------------------------------------------------------------

  static const _pkceChars =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';

  /// code_verifier を生成する（64文字）
  static String _generateCodeVerifier() {
    final rng = Random.secure();
    return List.generate(64, (_) => _pkceChars[rng.nextInt(_pkceChars.length)])
        .join();
  }

  /// code_challenge を生成する（S256: SHA256(code_verifier) → Base64URL）
  static String _generateCodeChallenge(String codeVerifier) {
    final bytes = utf8.encode(codeVerifier);
    final digest = sha256.convert(bytes);
    return _base64UrlEncode(Uint8List.fromList(digest.bytes));
  }

  /// state パラメータを生成する（16バイト → Base64URL）
  static String _generateState() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return _base64UrlEncode(Uint8List.fromList(bytes));
  }

  static String _base64UrlEncode(Uint8List bytes) {
    return base64Url.encode(bytes).replaceAll('=', '');
  }
}

/// ネットワークエラー時のUI
class _NetworkErrorView extends StatelessWidget {
  const _NetworkErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'ネットワークエラーが発生しました',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 8),
            const Text(
              'インターネット接続を確認してください',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: onRetry,
              child: const Text('再試行'),
            ),
          ],
        ),
      ),
    );
  }
}
