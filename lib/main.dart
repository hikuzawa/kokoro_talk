import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'src/ad/ad_manager.dart';
import 'src/analytics/analytics_manager.dart';
import 'src/config/app_config.dart';
import 'src/services/storage_service.dart';
import 'src/services/tts_service.dart';
import 'src/providers/theme_provider.dart';
import 'src/screens/main_navigation_screen.dart';
import 'src/theme/aura_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ローカルデータベース（Hive）の初期化
  final storageService = StorageService();
  await storageService.init();

  // 音声読み上げ（TTS）サービスの初期化
  final ttsService = TtsService(storageService);
  await ttsService.init();

  // アプリ内課金 (RevenueCat) の初期化
  // APIキーは --dart-define=RC_API_KEY_ANDROID=... / RC_API_KEY_IOS=... で注入します。
  try {
    final isTest = Platform.environment.containsKey('FLUTTER_TEST');
    if (!isTest && (Platform.isAndroid || Platform.isIOS)) {
      final apiKey = Platform.isAndroid
          ? AppConfig.revenueCatAndroidKey
          : AppConfig.revenueCatIosKey;

      if (apiKey.isEmpty) {
        debugPrint('RevenueCat APIキーが未設定のため、課金機能を無効化して起動します。');
      } else {
        if (kDebugMode) {
          await Purchases.setLogLevel(LogLevel.debug);
        }
        await Purchases.configure(PurchasesConfiguration(apiKey));
        debugPrint('RevenueCat SDK configured.');

        // 最新の購読状態を取得してローカルDBを更新
        await storageService.updatePremiumStatusFromNetwork();
      }
    }
  } catch (e) {
    debugPrint('RevenueCat initialization skipped or failed: $e');
  }

  // 広告と分析の初期化をバックグラウンドで開始
  // 設定ファイル未配置などのエラーで起動自体がクラッシュしないようtry-catchで保護します
  try {
    final adManager = AdManager();
    final analyticsManager = AnalyticsManager();
    await Future.wait([
      adManager.initialize(),
      analyticsManager.initialize(),
    ]).timeout(const Duration(seconds: 2));
  } catch (e) {
    debugPrint('Firebase or AdMob initialization skipped: $e');
  }

  runApp(
    MultiProvider(
      providers: [
        Provider<StorageService>.value(value: storageService),
        Provider<TtsService>.value(value: ttsService),
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(storageService),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          title: 'こころトーク',
          debugShowCheckedModeBanner: false,
          // 日本語向けアプリのため、標準UI（日付ピッカーやコンテキストメニュー等）も日本語で固定します。
          locale: const Locale('ja'),
          supportedLocales: const [Locale('ja'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AuraTheme.getPastelTheme(context, themeColorName: themeProvider.themeColorName),
          home: const MainNavigationScreen(),
        );
      },
    );
  }
}
