import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/backend_auth_client.dart';

// =============================================================================
// クライアント Providers
// =============================================================================

/// BackendAuthClientのProvider（バックエンド仲介フロー用）
///
/// アプリ側でoverrideして使用する。
/// ```dart
/// backendAuthClientProvider.overrideWithValue(
///   BackendAuthClient(
///     config: config,
///     backendBaseUrl: 'https://api.myapp.com',
///   ),
/// )
/// ```
final backendAuthClientProvider = Provider<BackendAuthClient?>(
  (ref) => null,
);
