import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:example/main.dart' as app;

void main() {
  testWidgets('設定が未入力のときはセットアップ画面が表示される', (tester) async {
    SharedPreferences.setMockInitialValues({});

    app.main();
    await tester.pumpAndSettle();

    expect(find.text('will_id_sdk Example'), findsOneWidget);
  });
}
