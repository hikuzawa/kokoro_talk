import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'src/ad/ad_manager.dart';
import 'src/analytics/analytics_manager.dart';
import 'src/services/storage_service.dart';
import 'src/services/tts_service.dart';
import 'src/providers/mood_provider.dart';
import 'src/providers/theme_provider.dart';
import 'src/screens/main_navigation_screen.dart';
import 'src/theme/aura_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 日本語ロケール（日付表示用）の初期化
  await initializeDateFormatting('ja_JP', null);

  // ローカルデータベース（Hive）の初期化
  final storageService = StorageService();
  await storageService.init();

  // 音声読み上げ（TTS）サービスの初期化
  final ttsService = TtsService(storageService);
  await ttsService.init();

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
          create: (_) => MoodProvider(storageService)..loadEntries(),
        ),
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
          theme: AuraTheme.getPastelTheme(context, themeColorName: themeProvider.themeColorName),
          home: const MainNavigationScreen(),
        );
      },
    );
  }
}
