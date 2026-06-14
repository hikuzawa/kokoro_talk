import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// 分析管理クラス（Firebase Analytics）
/// イベントの送信、ユーザープロパティの設定、画面遷移のトラッキングを管理します。
class AnalyticsManager {
  static final AnalyticsManager _instance = AnalyticsManager._internal();
  factory AnalyticsManager() => _instance;
  AnalyticsManager._internal();

  bool _isInitialized = false;
  late FirebaseAnalytics _analytics;

  /// Firebaseの初期化
  Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      // Firebaseがすでに別の場所で初期化されているかチェック
      if (Firebase.apps.isEmpty) {
        // 注: 本番環境では各プラットフォームの google-services.json / GoogleService-Info.plist の配置が必要です。
        // 未配置の場合にクラッシュしないよう、エラーハンドリングを挟んでいます。
        await Firebase.initializeApp();
      }
      _analytics = FirebaseAnalytics.instance;
      _isInitialized = true;
      debugPrint('Firebase Analyticsの初期化に成功しました。');
    } catch (e) {
      debugPrint('Firebase初期化エラー (設定ファイルが配置されていない可能性があります): $e');
    }
  }

  /// 画面遷移のログを送信
  Future<void> logScreenView({
    required String screenName,
    String? screenClass,
  }) async {
    if (!_isInitialized) {
      debugPrint('[Analytics Mock] ScreenView: $screenName');
      return;
    }
    try {
      await _analytics.logScreenView(
        screenName: screenName,
        screenClass: screenClass ?? screenName,
      );
    } catch (e) {
      debugPrint('logScreenViewエラー: $e');
    }
  }

  /// カスタムイベントのログを送信
  Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
  }) async {
    if (!_isInitialized) {
      debugPrint('[Analytics Mock] Event: $name, Parameters: $parameters');
      return;
    }
    try {
      await _analytics.logEvent(
        name: name,
        parameters: parameters,
      );
    } catch (e) {
      debugPrint('logEventエラー: $e');
    }
  }

  /// ユーザーIDを設定
  Future<void> setUserId(String? id) async {
    if (!_isInitialized) return;
    try {
      await _analytics.setUserId(id: id);
    } catch (e) {
      debugPrint('setUserIdエラー: $e');
    }
  }

  /// ユーザープロパティを設定
  Future<void> setUserProperty({
    required String name,
    required String? value,
  }) async {
    if (!_isInitialized) return;
    try {
      await _analytics.setUserProperty(name: name, value: value);
    } catch (e) {
      debugPrint('setUserPropertyエラー: $e');
    }
  }
}
