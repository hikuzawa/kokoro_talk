import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'package:kokoro_talk/src/screens/settings_screen.dart';
import 'package:kokoro_talk/src/services/purchase_service.dart';
import 'package:kokoro_talk/src/services/storage_service.dart';
import 'package:kokoro_talk/src/services/tts_service.dart';
import 'package:kokoro_talk/src/providers/theme_provider.dart';

void main() {
  // Flutterのバインディング初期化
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storageService;
  late TtsService ttsService;
  late Directory tempDir;

  setUp(() async {
    // flutter_ttsのMethodChannelをモック
    const MethodChannel('flutter_tts').setMockMethodCallHandler((MethodCall methodCall) async {
      if (methodCall.method == 'setLanguage') return 1;
      if (methodCall.method == 'setSpeechRate') return 1;
      if (methodCall.method == 'setPitch') return 1;
      return null;
    });

    tempDir = await Directory.systemTemp.createTemp('settings_screen_test_');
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
    // モックのクリア
    const MethodChannel('flutter_tts').setMockMethodCallHandler(null);
  });

  testWidgets('SettingsScreenが正しく描画され、設定項目が表示されていること', (WidgetTester tester) async {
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
        child: const MaterialApp(
          home: SettingsScreen(),
        ),
      ),
    );

    // ロード待ち
    await tester.pumpAndSettle();

    // タイトルと各セクション、主要なリスト項目が表示されていることを検証
    expect(find.text('せっていとカードかんり'), findsOneWidget);
    expect(find.text('ココロプレミアム'), findsOneWidget);
    expect(find.text('ココロプレミアム (買い切り)'), findsOneWidget);
    expect(find.text('カードのかんり'), findsOneWidget);
    expect(find.text('あたらしくカードをつくる'), findsOneWidget);
    expect(find.text('つくったカードをかんりする'), findsOneWidget);

    // 買い切りに変更したため、定期購読を示す表記が残っていないこと
    expect(find.textContaining('月額'), findsNothing);
    expect(find.textContaining('サブスクリプション'), findsNothing);
  });
}
