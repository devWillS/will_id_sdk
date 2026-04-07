import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/will_id_config.dart';

/// WillIdConfigのProvider
///
/// アプリ側でoverrideして使用する。
/// ```dart
/// ProviderScope(
///   overrides: [
///     willIdConfigProvider.overrideWithValue(
///       WillIdConfig(
///         clientId: 'your-client-id',
///         redirectUri: 'yourapp://auth/callback',
///       ),
///     ),
///   ],
///   child: MyApp(),
/// )
/// ```
final willIdConfigProvider = Provider<WillIdConfig>(
  (ref) => throw UnimplementedError(
    'willIdConfigProviderはProviderScopeのoverridesで設定してください。',
  ),
);
