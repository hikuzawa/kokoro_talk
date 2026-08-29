import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kokoro_talk/src/screens/parent_gate_screen.dart';

/// 画面に表示されている漢数字の計算式から、正解を読み取るヘルパー。
int _readAnswerFromQuestion(WidgetTester tester) {
  const kanji = ['〇', '一', '二', '三', '四', '五', '六', '七', '八', '九'];

  final questionText = tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => t.data)
      .whereType<String>()
      .firstWhere((text) => text.contains('＋') && text.contains('＝'));

  final parts = questionText.split('＋');
  final left = kanji.indexOf(parts[0].trim());
  final right = kanji.indexOf(parts[1].split('＝')[0].trim());
  return left + right;
}

Finder _key(String keyId) => find.byKey(ValueKey('parent_gate_key_$keyId'));

Future<void> _tapNumber(WidgetTester tester, int value) async {
  for (final digit in value.toString().split('')) {
    await tester.tap(_key(digit));
    await tester.pump();
  }
}

void main() {
  Widget wrap(Widget child) => MaterialApp(home: child);

  /// 実機の縦長画面に近いサイズで描画する（既定の 800x600 では縦に収まらない）
  Future<void> pumpAtPhoneSize(WidgetTester tester, Widget child) async {
    await tester.binding.setSurfaceSize(const Size(414, 896));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(wrap(child));
    await tester.pumpAndSettle();
  }

  testWidgets('計算に正解すると true を返して閉じること', (tester) async {
    bool? result;

    await pumpAtPhoneSize(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                result = await ParentGateScreen.show(context);
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('保護者の方へ'), findsOneWidget);

    await _tapNumber(tester, _readAnswerFromQuestion(tester));
    await tester.tap(_key('ok'));
    await tester.pumpAndSettle();

    expect(result, true);
    expect(find.text('保護者の方へ'), findsNothing);
  });

  testWidgets('答えを間違えるとエラーを表示し、画面に留まること', (tester) async {
    await pumpAtPhoneSize(tester, const ParentGateScreen());

    // 出題は 6〜18 の範囲なので、99 は必ず不正解になる
    await _tapNumber(tester, 99);
    await tester.tap(_key('ok'));
    await tester.pumpAndSettle();

    expect(find.textContaining('こたえが ちがいます'), findsOneWidget);
    expect(find.text('保護者の方へ'), findsOneWidget);
  });

  testWidgets('誤答後は問題が差し替わり、入力がクリアされること', (tester) async {
    await pumpAtPhoneSize(tester, const ParentGateScreen());

    await _tapNumber(tester, 99);
    await tester.tap(_key('ok'));
    await tester.pumpAndSettle();

    // 入力欄がプレースホルダーに戻っている
    expect(find.text('‥'), findsOneWidget);
    expect(find.text('99'), findsNothing);
  });

  testWidgets('未入力では1文字消すボタンも押せないこと', (tester) async {
    await pumpAtPhoneSize(tester, const ParentGateScreen());

    final backButton = tester.widget<InkWell>(
      find.descendant(of: _key('back'), matching: find.byType(InkWell)),
    );
    expect(backButton.onTap, isNull);

    await tester.tap(_key('5'));
    await tester.pump();

    final enabled = tester.widget<InkWell>(
      find.descendant(of: _key('back'), matching: find.byType(InkWell)),
    );
    expect(enabled.onTap, isNotNull);
  });

  testWidgets('未入力では決定ボタンが押せないこと', (tester) async {
    await pumpAtPhoneSize(tester, const ParentGateScreen());

    final okButton = tester.widget<InkWell>(
      find.descendant(of: _key('ok'), matching: find.byType(InkWell)),
    );
    expect(okButton.onTap, isNull);

    // 1文字入力すると押せるようになる
    await tester.tap(_key('7'));
    await tester.pump();

    final enabled = tester.widget<InkWell>(
      find.descendant(of: _key('ok'), matching: find.byType(InkWell)),
    );
    expect(enabled.onTap, isNotNull);
  });

  testWidgets('入力は2桁までに制限されること', (tester) async {
    await pumpAtPhoneSize(tester, const ParentGateScreen());

    await _tapNumber(tester, 123);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('123'), findsNothing);
  });
}
