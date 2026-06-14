import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kokoro_talk/src/screens/parent_gate_screen.dart';

void main() {
  testWidgets('ParentGateScreenが正しく描画され、初期状態でボタンが無効であること', (WidgetTester tester) async {
    // 保護者ゲート遷移後のダミー画面
    const destination = Scaffold(
      body: Text('設定画面'),
    );

    // テスト環境でウィジェットをビルド
    await tester.pumpWidget(const MaterialApp(
      home: ParentGateScreen(destinationScreen: destination),
    ));

    // タイトルと説明文が表示されていることを検証
    expect(find.text('ほごしゃゲート'), findsOneWidget);
    expect(find.text('おとなのひとが かくにんしてください'), findsOneWidget);

    // キーパッドの主要な数字やクリア・バックスペースキーが表示されていることを検証
    expect(find.text('1'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('9'), findsOneWidget);
    expect(find.text('C'), findsOneWidget);
    expect(find.text('⌫'), findsOneWidget);

    // 入力がない状態では「OK (すすむ)」ボタンが無効（disabled）になっていることを確認
    final okButtonFinder = find.ancestor(
      of: find.text('OK (すすむ)'),
      matching: find.byType(ElevatedButton),
    );
    expect(okButtonFinder, findsOneWidget);
    
    final okButton = tester.widget<ElevatedButton>(okButtonFinder);
    expect(okButton.enabled, false);
  });
}
