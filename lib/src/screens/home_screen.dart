import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../theme/aura_theme.dart';
import '../providers/mood_provider.dart';
import 'record_screen.dart';
import 'insights_screen.dart';

/// Auraのメインホーム画面。
/// 心地よい浮遊アニメーションを行うオーラボールを中心に据え、瞑想的な雰囲気を演出します。
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late AnimationController _floatingController;
  late AnimationController _pulseController;
  late Animation<double> _floatingAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    // 浮遊アニメーション（上下運動、周期4秒）
    _floatingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _floatingAnimation = Tween<double>(begin: -12.0, end: 12.0).animate(
      CurvedAnimation(parent: _floatingController, curve: Curves.easeInOut),
    );

    // 呼吸パルスアニメーション（拡大縮小、周期6秒）
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _floatingController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  // 時間帯に応じた禅の挨拶メッセージを取得
  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) {
      return '穏やかな朝を\n今日を優しく始めましょう';
    } else if (hour >= 12 && hour < 18) {
      return '心地よい午後を\n今ここに意識を向けましょう';
    } else {
      return '静かな夜を\n今日の自分を労いましょう';
    }
  }

  @override
  Widget build(BuildContext context) {
    final formattedDate = DateFormat('EEEE, MMMM d', 'ja_JP').format(DateTime.now());

    return Scaffold(
      backgroundColor: AuraTheme.background,
      body: Consumer<MoodProvider>(
        builder: (context, moodProvider, child) {
          // 最新の感情レコードを取得（存在しなければデフォルト3.0）
          final latestEntry = moodProvider.entries.isNotEmpty ? moodProvider.entries.first : null;
          final moodValue = latestEntry?.moodValue ?? 3.0;
          final auraColors = AuraTheme.getInterpolatedColors(moodValue);

          return Stack(
            children: [
              // 背景の微細なグラデーションオーラエフェクト
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.center,
                      radius: 1.5,
                      colors: [
                        auraColors.first.withOpacity(0.08),
                        AuraTheme.background,
                      ],
                    ),
                  ),
                ),
              ),

              // コンテンツエリア
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ヘッダー情報（日付と心に響く禅のメッセージ）
                      const SizedBox(height: 20),
                      Text(
                        formattedDate.toUpperCase(),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.w700,
                              color: AuraTheme.textMuted,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _getGreeting(),
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      
                      const Spacer(),

                      // メインの浮遊＆拍動するオーラボール
                      GestureDetector(
                        onTap: () => _navigateToRecord(context),
                        child: AnimatedBuilder(
                          animation: Listenable.merge([_floatingController, _pulseController]),
                          builder: (context, child) {
                            return Transform.translate(
                              offset: Offset(0, _floatingAnimation.value),
                              child: Transform.scale(
                                scale: _pulseAnimation.value,
                                child: Center(
                                  child: Container(
                                    width: 240,
                                    height: 240,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: auraColors,
                                        radius: 0.85,
                                      ),
                                      boxShadow: [
                                        // 幻想的な発光エフェクト（オーラの輝き）
                                        BoxShadow(
                                          color: auraColors.first.withOpacity(0.6),
                                          blurRadius: 60,
                                          spreadRadius: 10,
                                        ),
                                        BoxShadow(
                                          color: (auraColors.length > 1 ? auraColors[1] : auraColors.first).withOpacity(0.4),
                                          blurRadius: 40,
                                          offset: const Offset(10, 10),
                                        ),
                                      ],
                                    ),
                                    child: Center(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(120),
                                        child: BackdropFilter(
                                          filter: ColorFilter.mode(
                                            Colors.white.withOpacity(0.05),
                                            BlendMode.srcOver,
                                          ),
                                          child: Container(
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: Colors.white.withOpacity(0.15),
                                                width: 1,
                                              ),
                                            ),
                                            child: Text(
                                              latestEntry != null
                                                  ? AuraTheme.moodLabels[latestEntry.moodValue.round()]?.icon ?? '🍃'
                                                  : '🧘',
                                              style: const TextStyle(fontSize: 56),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      
                      const Spacer(),

                      // 下部ナビゲーションエリア
                      Column(
                        children: [
                          // チェックインボタン
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(30),
                              gradient: LinearGradient(
                                colors: auraColors,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: auraColors.first.withOpacity(0.3),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: ElevatedButton(
                              onPressed: () => _navigateToRecord(context),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                padding: const EdgeInsets.symmetric(vertical: 18),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  latestEntry != null ? '今の気分をアップデートする' : '今日の気分を記録する',
                                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          
                          // 履歴と分析ボタン（インサイト）
                          TextButton.icon(
                            onPressed: () => _navigateToInsights(context),
                            icon: const Icon(Icons.analytics_outlined, color: AuraTheme.accent, size: 20),
                            label: const Text(
                              '心のインサイトを見る',
                              style: TextStyle(
                                color: AuraTheme.accent,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _navigateToRecord(BuildContext context) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const RecordScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          var begin = const Offset(0.0, 1.0);
          var end = Offset.zero;
          var curve = Curves.easeOutQuart;
          var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
      ),
    );
  }

  void _navigateToInsights(BuildContext context) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const InsightsScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          var begin = const Offset(1.0, 0.0);
          var end = Offset.zero;
          var curve = Curves.easeOutQuart;
          var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
      ),
    );
  }
}
