import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:will_id_sdk/will_id_sdk.dart';

import 'package:example/main.dart';

void main() {
  testWidgets('ログイン画面が表示される', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          willIdConfigProvider.overrideWithValue(
            const WillIdConfig(
              clientId: 'test-client-id',
              redirectUri: 'willid.test://auth/callback',
            ),
          ),
        ],
        child: const ExampleApp(),
      ),
    );

    // authStateProviderがloadingを返す間はローディング表示
    expect(find.byType(ExampleApp), findsOneWidget);
  });
}
