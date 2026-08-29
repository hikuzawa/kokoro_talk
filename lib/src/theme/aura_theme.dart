import 'package:flutter/material.dart';

/// こころトークのデザインシステム (Soft Tactile / Kokoro Design System)。
///
/// 感覚過敏に配慮した淡いパステル配色、誤タップを防ぐ大きめの余白と角丸、
/// おもちゃのような立体ボタンの装飾をまとめて管理します。
class AuraTheme {
  // --- 基本パレット ---
  static const Color pastelBackground = Color(0xFFFAF8F5); // 目に優しいアイボリー
  static const Color pastelSurface = Color(0xFFFFFFFF);
  static const Color pastelTextPrimary = Color(0xFF2C3E50); // 穏やかなダークブルーグレー
  static const Color pastelTextSecondary = Color(0xFF7F8C8D);
  static const Color pastelAccent = Color(0xFF8A88FF); // 優しいラベンダーブルー

  // --- カテゴリ別の背景用パステルカラー ---
  static const Color categoryBasicColor = Color(0xFFE6DBFF); // ペールパープル（きほん）
  static const Color categoryFeelingColor = Color(0xFFFFD1D1); // ペールピンク
  static const Color categoryFoodColor = Color(0xFFFFEAA7); // ペールイエロー
  static const Color categoryActionColor = Color(0xFFD2F1D2); // ペールグリーン
  static const Color categoryPlaceColor = Color(0xFFD1E8FF); // ペールブルー

  /// カテゴリ名から対応するパステル色を返します。未知のカテゴリはグレーにフォールバックします。
  static Color categoryColor(String category) {
    switch (category) {
      case 'きほん':
        return categoryBasicColor;
      case 'きもち':
        return categoryFeelingColor;
      case 'たべもの':
        return categoryFoodColor;
      case 'あくしょん':
        return categoryActionColor;
      case 'ばしょ':
        return categoryPlaceColor;
      default:
        return const Color(0xFFE0E0E0);
    }
  }

  /// Soft Tactile 用のカード装飾。
  static BoxDecoration softTactileCardDecoration(Color baseColor) {
    return BoxDecoration(
      color: Color.alphaBlend(baseColor.withValues(alpha: 0.15), pastelSurface),
      borderRadius: BorderRadius.circular(24), // ぷっくりとした大きめの丸み
      border: Border.all(color: baseColor, width: 2),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 16,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  /// おもちゃ風 3D ボタン用の立体シャドウ装飾。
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
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, 4),
              ),
            ],
    );
  }

  // --- プレミアムテーマカラーのバリエーション ---
  static const Map<String, Color> themeColors = {
    'pastel': Color(0xFF8A88FF), // ラベンダーブルー (標準)
    'pastel_pink': Color(0xFFEA8DA0), // パステルピンク
    'pastel_blue': Color(0xFF4A9FD8), // パステルブルー
    'pastel_green': Color(0xFF3E9B5F), // パステルグリーン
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
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: pastelTextPrimary,
        ),
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: pastelTextPrimary,
        ),
        bodyLarge: TextStyle(
          fontSize: 18, // 子どもでも見やすいように大きめ
          color: pastelTextPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 16,
          color: pastelTextSecondary,
        ),
      ),
      useMaterial3: true,
    );
  }
}
