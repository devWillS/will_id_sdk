/// Will ID SDK - OAuth2認証SDK for KIRAQ, tsumreco, conan_tcg
library;

// 認証クライアント（公開API）
export 'src/auth/auth_exception.dart';
export 'src/auth/backend_auth_client.dart';
export 'src/auth/will_id_auth_client.dart';

// データモデル
export 'src/models/app_session.dart';
export 'src/models/auth_code_result.dart';
export 'src/models/auth_token.dart';
export 'src/models/authorize_request.dart';
export 'src/models/supporter_status.dart';
export 'src/models/will_id_config.dart';
export 'src/models/will_id_user.dart';

// APIクライアント
export 'src/api/will_id_api_client.dart';

// Riverpod Providers
export 'src/providers/will_id_config_provider.dart';
export 'src/providers/will_id_providers.dart';

// 非公開（intentionally not exported）:
// - src/auth/token_storage.dart
// - src/auth/pkce_helper.dart
// - src/auth/app_session_storage.dart
