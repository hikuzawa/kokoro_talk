import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'package:kokoro_talk/src/providers/theme_provider.dart';
import 'package:kokoro_talk/src/screens/main_navigation_screen.dart';
import 'package:kokoro_talk/src/services/purchase_service.dart';
import 'package:kokoro_talk/src/services/storage_service.dart';
import 'package:kokoro_talk/src/services/tts_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storageService;
  late TtsService ttsService;
  late Directory tempDir;

  setUp(() async {
    const MethodChannel('flutter_tts').setMockMethodCallHandler((call) async => 1);

    tempDir = await Directory.systemTemp.createTemp('kokoro_nav_test_');
    storageService = StorageService();
    await storageService.init(databasePath: tempDir.path);
    ttsService = TtsService(storageService);
    await ttsService.init();
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
    const MethodChannel('flutter_tts').setMockMethodCallHandler(null);
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(414, 896));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<StorageService>.value(value: storageService),
          Provider<TtsService>.value(value: ttsService),
          ChangeNotifierProvider<ThemeProvider>(
            create: (_) => ThemeProvider(storageService),
          ),
          ChangeNotifierProvider<PremiumController>(
            create: (_) => PremiumController(PurchaseService(), storageService),
          ),
        ],
        child: const MaterialApp(home: MainNavigationScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('設定タブは保護者確認を通らないと開けないこと', (tester) async {
    await pumpApp(tester);

    // 初期表示はコミュニケーションボード
    expect(find.text('こころトーク'), findsWidgets);

    await tester.tap(find.text('せってい'));
    await tester.pumpAndSettle();

    // 保護者確認が表示され、設定画面はまだ開かれていない
    expect(find.text('保護者の方へ'), findsOneWidget);
    expect(find.text('せっていとカードかんり'), findsNothing);
  });

  testWidgets('保護者確認をキャンセルすると設定タブに切り替わらないこと', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('せってい'));
    await tester.pumpAndSettle();

    // 閉じるボタンでゲートを離脱する
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();

    expect(find.text('保護者の方へ'), findsNothing);
    expect(find.text('せっていとカードかんり'), findsNothing);
  });
}
