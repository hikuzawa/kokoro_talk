import 'package:flutter/material.dart';

/// Auraアプリのデザインシステムを定義するテーマクラス。
/// 感情レベルごとのプレミアムなグラデーション配色、ダークモード基準のフォント、シャドウなどを管理します。
class AuraTheme {
  // 基本的なカラーパレット（ダーク禅モード）
  static const Color background = Color(0xFF0F0F13);
  static const Color surface = Color(0xFF18181F);
  static const Color surfaceLight = Color(0xFF23232F);
  static const Color textPrimary = Color(0xFFF0F0F5);
  static const Color textSecondary = Color(0xFF9E9EAF);
  static const Color textMuted = Color(0xFF5A5A6A);
  static const Color accent = Color(0xFF8A88FF);

  // マインドフルネスに適したフォントスタイル（標準のMaterialデザインを拡張）
  static TextTheme textTheme(BuildContext context) {
    return TextTheme(
      displayLarge: const TextStyle(
        fontFamily: 'Outfit',
        fontSize: 36,
        fontWeight: FontWeight.bold,
        color: textPrimary,
        letterSpacing: -0.5,
      ),
      headlineMedium: const TextStyle(
        fontFamily: 'Outfit',
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: textPrimary,
        letterSpacing: -0.2,
      ),
      titleLarge: const TextStyle(
        fontFamily: 'Outfit',
        fontSize: 20,
        fontWeight: FontWeight.w500,
        color: textPrimary,
      ),
      bodyLarge: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 16,
        color: textPrimary,
        height: 1.5,
      ),
      bodyMedium: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        color: textSecondary,
        height: 1.4,
      ),
      labelLarge: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: textPrimary,
      ),
    );
  }

  // 感情レベル（1〜5）に対応するプレミアムなグラデーション色定義
  // 1: 深い孤独・悲しみ（スレートブルー〜ディープナイト）
  // 2: 停滞・少し沈む（ダスティインディゴ〜フォグブルー）
  // 3: 平穏・ニュートラル（セージグリーン〜ソフトミント）
  // 4: 喜び・前向き（アプリコットピーチ〜ローズコーラル）
  // 5: 歓喜・エネルギー（パッションオレンジ〜ネオンマゼンタ）
  static const Map<int, List<Color>> moodGradMap = {
    1: [Color(0xFF2C3E50), Color(0xFF1A252F), Color(0xFF0F171E)],
    2: [Color(0xFF4A5568), Color(0xFF3182CE), Color(0xFF2B6CB0)],
    3: [Color(0xFF48BB78), Color(0xFF319795), Color(0xFF2C7A7B)],
    4: [Color(0xFFED8936), Color(0xFFECC94B), Color(0xFFD69E2E)],
    5: [Color(0xFFFF5E62), Color(0xFFFF9966), Color(0xFFFF5E62)],
  };

  // 感情レベルごとの日本語および英語表現
  static const Map<int, MoodLabels> moodLabels = {
    1: MoodLabels(ja: 'とても沈んでいる', en: 'Deeply Low', icon: '🌌'),
    2: MoodLabels(ja: '少しもやもやする', en: 'Slightly Down', icon: '🌫️'),
    3: MoodLabels(ja: '穏やか・平穏', en: 'Calm & Neutral', icon: '🍃'),
    4: MoodLabels(ja: '心地よく前向き', en: 'Positive & Bright', icon: '☀️'),
    5: MoodLabels(ja: 'エネルギッシュ！', en: 'Vibrant & Joyful', icon: '🔥'),
  };

  /// 指定された感情値（1.0〜5.0）に応じたグラデーションカラーの補間（ブレンド）リストを返します。
  /// スライダー移動時に滑らかなカラー変化を実現するために使用します。
  static List<Color> getInterpolatedColors(double moodValue) {
    if (moodValue <= 1.0) return moodGradMap[1]!;
    if (moodValue >= 5.0) return moodGradMap[5]!;

    int lowerKey = moodValue.floor();
    int upperKey = moodValue.ceil();
    if (lowerKey == upperKey) {
      return moodGradMap[lowerKey]!;
    }

    double ratio = moodValue - lowerKey;
    List<Color> lowerColors = moodGradMap[lowerKey]!;
    List<Color> upperColors = moodGradMap[upperKey]!;

    List<Color> interpolated = [];
    for (int i = 0; i < lowerColors.length; i++) {
      Color c1 = lowerColors[i];
      // カラー数が異なる場合の安全策
      Color c2 = upperColors[i < upperColors.length ? i : upperColors.length - 1];
      interpolated.add(Color.lerp(c1, c2, ratio)!);
    }
    return interpolated;
  }

  // アプリ全体のデコレーション
  static BoxDecoration cardDecoration = BoxDecoration(
    color: surface,
    borderRadius: BorderRadius.circular(24),
    border: Border.all(color: const Color(0xFF262635), width: 1),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withOpacity(0.3),
        blurRadius: 16,
        offset: const Offset(0, 8),
      ),
    ],
  );

  static BoxDecoration glassDecoration = BoxDecoration(
    color: Colors.white.withOpacity(0.03),
    borderRadius: BorderRadius.circular(24),
    border: Border.all(color: Colors.white.withOpacity(0.08), width: 1),
  );

  // --- こころトーク用 パステル調テーマ定義 (Soft Tactile / Kokoro Design System) ---
  static const Color pastelBackground = Color(0xFFFAF8F5); // 目に優しいアイボリー
  static const Color pastelSurface = Color(0xFFFFFFFF);
  static const Color pastelTextPrimary = Color(0xFF2C3E50); // 穏やかなダークブルーグレー
  static const Color pastelTextSecondary = Color(0xFF7F8C8D);
  static const Color pastelAccent = Color(0xFF8A88FF); // 優しいラベンダーブルー

  // カテゴリ別の背景用パステルカラー
  static const Color categoryFeelingColor = Color(0xFFFFD1D1); // ペールピンク
  static const Color categoryFoodColor = Color(0xFFFFEAA7); // ペールイエロー
  static const Color categoryActionColor = Color(0xFFD2F1D2); // ペールグリーン
  static const Color categoryPlaceColor = Color(0xFFD1E8FF); // ペールブルー

  // Soft Tactile 用のデコレーション定義
  static BoxDecoration softTactileCardDecoration(Color baseColor) {
    return BoxDecoration(
      color: baseColor.withOpacity(0.15),
      borderRadius: BorderRadius.circular(24), // ぷっくりとした大きめの丸み
      border: Border.all(color: baseColor, width: 2),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.04),
          blurRadius: 16,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  // おもちゃ風 3D ボタン用の立体シャドウ装飾
  static BoxDecoration get3dButtonDecoration({
    required Color baseColor,
    required Color shadowColor,
    bool isPressed = false,
  }) {
    return BoxDecoration(
      color: baseColor,
      borderRadius: BorderRadius.circular(32),
      boxShadow: isPressed
          ? []
          : [
              BoxShadow(
                color: shadowColor,
                offset: const Offset(0, 4), // 押し込み感のある3D厚み
              ),
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 4),
              ),
            ],
    );
  }

  // プレミアムテーマカラーのバリエーション
  static const Map<String, Color> themeColors = {
    'pastel': Color(0xFF8A88FF), // ラベンダーブルー (標準)
    'pastel_pink': Color(0xFFFFB5B5), // パステルピンク
    'pastel_blue': Color(0xFF9AD0F5), // パステルブルー
    'pastel_green': Color(0xFF98E298), // パステルグリーン
  };

  static ThemeData getPastelTheme(BuildContext context, {String themeColorName = 'pastel'}) {
    final activeColor = themeColors[themeColorName] ?? pastelAccent;
    return ThemeData(
      brightness: Brightness.light,
      primaryColor: activeColor,
      scaffoldBackgroundColor: pastelBackground,
      colorScheme: ColorScheme.light(
        primary: activeColor,
        secondary: const Color(0xFFF1F2F6),
        surface: pastelSurface,
        onPrimary: Colors.white,
        onSurface: pastelTextPrimary,
      ),
      cardTheme: CardThemeData(
        color: pastelSurface,
        elevation: 0, // Soft Tactile ではフラット＋カスタムBoxShadowで管理するため、デフォルト影はオフ
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24), // 24px のぷっくりした角丸
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Quicksand',
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontFamily: 'Quicksand',
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: pastelTextPrimary,
        ),
        titleLarge: TextStyle(
          fontFamily: 'Quicksand',
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: pastelTextPrimary,
        ),
        bodyLarge: TextStyle(
          fontFamily: 'Quicksand',
          fontSize: 18, // 子どもでも見やすいように大きめ
          color: pastelTextPrimary,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'Quicksand',
          fontSize: 16,
          color: pastelTextSecondary,
        ),
      ),
      useMaterial3: true,
    );
  }
}

class MoodLabels {
  final String ja;
  final String en;
  final String icon;

  const MoodLabels({required this.ja, required this.en, required this.icon});
}

