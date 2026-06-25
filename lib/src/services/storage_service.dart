import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../models/card_model.dart';
import '../models/mood_entry.dart';

/// アプリ全体の永続化ストレージおよびデータベースの管理サービス。
/// 絵カード、環境設定、既存の感情日記データをHiveで永続化します。
class StorageService {
  static const String _cardBoxName = 'cards_box';
  static const String _settingsBoxName = 'settings_box';
  static const String _moodBoxName = 'mood_entries_box';

  /// Hiveデータベースの初期化と各モデルのアダプター登録を行います。
  /// [databasePath] が指定された場合は、テスト用途などのために Hive.init(path) を使用します。
  Future<void> init({String? databasePath}) async {
    if (databasePath != null) {
      Hive.init(databasePath);
    } else {
      await Hive.initFlutter();
    }

    // 重複登録を避けるため、未登録の場合のみアダプターを登録
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(CardModelAdapter());
    }

    // 各データ用ボックスをオープン
    await Hive.openBox<CardModel>(_cardBoxName);
    await Hive.openBox(_settingsBoxName);
    await Hive.openBox(_moodBoxName);

    // プリセット絵カードの自動登録ロジック
    await _initPresetCardsIfNeeded();
  }

  /// 初期起動時にプリセットカード（きもち、たべもの、あくしょん、ばしょ）を自動登録する
  Future<void> _initPresetCardsIfNeeded() async {
    final box = Hive.box<CardModel>(_cardBoxName);
    if (box.isEmpty) {
      final List<CardModel> presets = [
        // カテゴリ: きもち
        CardModel(
          id: 'preset_feeling_happy',
          name: 'うれしい',
          imagePath: 'assets/images/preset/happy.png',
          category: 'きもち',
          isPreset: true,
        ),
        CardModel(
          id: 'preset_feeling_sad',
          name: 'かなしい',
          imagePath: 'assets/images/preset/sad.png',
          category: 'きもち',
          isPreset: true,
        ),
        CardModel(
          id: 'preset_feeling_angry',
          name: 'おこる',
          imagePath: 'assets/images/preset/angry.png',
          category: 'きもち',
          isPreset: true,
        ),
        CardModel(
          id: 'preset_feeling_tired',
          name: 'つかれた',
          imagePath: 'assets/images/preset/tired.png',
          category: 'きもち',
          isPreset: true,
        ),

        // カテゴリ: たべもの
        CardModel(
          id: 'preset_food_rice',
          name: 'ごはん',
          imagePath: 'assets/images/preset/rice.png',
          category: 'たべもの',
          isPreset: true,
        ),
        CardModel(
          id: 'preset_food_water',
          name: 'おみず',
          imagePath: 'assets/images/preset/water.png',
          category: 'たべもの',
          isPreset: true,
        ),
        CardModel(
          id: 'preset_food_apple',
          name: 'りんご',
          imagePath: 'assets/images/preset/apple.png',
          category: 'たべもの',
          isPreset: true,
        ),
        CardModel(
          id: 'preset_food_milk',
          name: 'ぎゅうにゅう',
          imagePath: 'assets/images/preset/milk.png',
          category: 'たべもの',
          isPreset: true,
        ),

        // カテゴリ: あくしょん
        CardModel(
          id: 'preset_action_toilet',
          name: 'トイレ',
          imagePath: 'assets/images/preset/toilet.png',
          category: 'あくしょん',
          isPreset: true,
        ),
        CardModel(
          id: 'preset_action_sleep',
          name: 'ねる',
          imagePath: 'assets/images/preset/sleep.png',
          category: 'あくしょん',
          isPreset: true,
        ),
        CardModel(
          id: 'preset_action_play',
          name: 'あそぶ',
          imagePath: 'assets/images/preset/play.png',
          category: 'あくしょん',
          isPreset: true,
        ),
        CardModel(
          id: 'preset_action_cleanup',
          name: 'かたづけ',
          imagePath: 'assets/images/preset/cleanup.png',
          category: 'あくしょん',
          isPreset: true,
        ),

        // カテゴリ: ばしょ
        CardModel(
          id: 'preset_place_home',
          name: 'いえ',
          imagePath: 'assets/images/preset/home.png',
          category: 'ばしょ',
          isPreset: true,
        ),
        CardModel(
          id: 'preset_place_school',
          name: 'がっこう',
          imagePath: 'assets/images/preset/school.png',
          category: 'ばしょ',
          isPreset: true,
        ),
        CardModel(
          id: 'preset_place_park',
          name: 'こうえん',
          imagePath: 'assets/images/preset/park.png',
          category: 'ばしょ',
          isPreset: true,
        ),
        CardModel(
          id: 'preset_place_room',
          name: 'おへや',
          imagePath: 'assets/images/preset/room.png',
          category: 'ばしょ',
          isPreset: true,
        ),
      ];

      for (var card in presets) {
        await box.put(card.id, card);
      }
    }
  }

  // --- 絵カード (CardModel) 関連 of 操作 ---
  
  /// すべての絵カードを取得します。
  List<CardModel> getAllCards() {
    final box = Hive.box<CardModel>(_cardBoxName);
    return box.values.toList();
  }

  /// カテゴリ別の絵カードを取得します。
  List<CardModel> getCardsByCategory(String category) {
    final box = Hive.box<CardModel>(_cardBoxName);
    return box.values.where((card) => card.category == category).toList();
  }

  /// 絵カードを保存（追加または更新）します。
  Future<void> saveCard(CardModel card) async {
    final box = Hive.box<CardModel>(_cardBoxName);
    await box.put(card.id, card);
  }

  /// 絵カードを削除します（プリセットカードは削除できないように保護します）。
  Future<void> deleteCard(String id) async {
    final box = Hive.box<CardModel>(_cardBoxName);
    final card = box.get(id);
    if (card != null && !card.isPreset) {
      await box.delete(id);
    }
  }

  // --- 設定 (Settings) 関連の操作 ---

  /// 音声読み上げの速度（Speech Rate）を取得します（デフォルト: 0.5）
  double getSpeechRate() {
    final box = Hive.box(_settingsBoxName);
    return (box.get('speech_rate', defaultValue: 0.5) as num).toDouble();
  }

  /// 音声読み上げの速度を保存します。
  Future<void> saveSpeechRate(double rate) async {
    final box = Hive.box(_settingsBoxName);
    await box.put('speech_rate', rate);
  }

  /// 音声読み上げのピッチ（Pitch）を取得します（デフォルト: 1.0）
  double getSpeechPitch() {
    final box = Hive.box(_settingsBoxName);
    return (box.get('speech_pitch', defaultValue: 1.0) as num).toDouble();
  }

  /// 音声読み上げのピッチを保存します。
  Future<void> saveSpeechPitch(double pitch) async {
    final box = Hive.box(_settingsBoxName);
    await box.put('speech_pitch', pitch);
  }

  /// ダークモード設定を取得します（デフォルト: true）
  bool getDarkMode() {
    final box = Hive.box(_settingsBoxName);
    return box.get('dark_mode', defaultValue: true) as bool;
  }

  /// ダークモード設定を保存します。
  Future<void> saveDarkMode(bool isDark) async {
    final box = Hive.box(_settingsBoxName);
    await box.put('dark_mode', isDark);
  }

  /// プレミアムプランに加入しているか（デフォルト: false）
  bool isPremium() {
    final box = Hive.box(_settingsBoxName);
    return box.get('is_premium', defaultValue: false) as bool;
  }

  /// プレミアムプラン設定を保存します。
  Future<void> savePremium(bool isPremium) async {
    final box = Hive.box(_settingsBoxName);
    await box.put('is_premium', isPremium);
  }

  /// オンライン上の最新のサブスクリプション購読状態を非同期に問い合わせ、ローカルキャッシュを更新します。
  Future<bool> updatePremiumStatusFromNetwork() async {
    try {
      final isTest = Platform.environment.containsKey('FLUTTER_TEST');
      if (isTest) return isPremium();

      final customerInfo = await Purchases.getCustomerInfo();
      // "premium_entitlement" は RevenueCat コンソールで設定する Entitlement ID です。
      final isEntitled = customerInfo.entitlements.all['premium_entitlement']?.isActive ?? false;
      
      await savePremium(isEntitled);
      debugPrint('Sync subscription status from RevenueCat: $isEntitled');
      return isEntitled;
    } catch (e) {
      debugPrint('Failed to update premium status from network: $e');
      return isPremium(); // 失敗時は現在のローカルキャッシュの値を維持
    }
  }

  /// 自動読み上げが有効か（デフォルト: true）
  bool isAutoRead() {
    final box = Hive.box(_settingsBoxName);
    return box.get('is_auto_read', defaultValue: true) as bool;
  }

  /// 自動読み上げ設定を保存します。
  Future<void> saveAutoRead(bool isAutoRead) async {
    final box = Hive.box(_settingsBoxName);
    await box.put('is_auto_read', isAutoRead);
  }

  /// タップ時のバイブレーション（しんどう）が有効か（デフォルト: true）
  bool isVibrationEnabled() {
    final box = Hive.box(_settingsBoxName);
    return box.get('is_vibration_enabled', defaultValue: true) as bool;
  }

  /// バイブレーション設定を保存します。
  Future<void> saveVibrationEnabled(bool isEnabled) async {
    final box = Hive.box(_settingsBoxName);
    await box.put('is_vibration_enabled', isEnabled);
  }

  /// アプリのテーマカラーを取得します（デフォルト: 'pastel'）
  String getThemeColor() {
    final box = Hive.box(_settingsBoxName);
    return box.get('theme_color', defaultValue: 'pastel') as String;
  }

  /// アプリのテーマカラーを保存します。
  Future<void> saveThemeColor(String color) async {
    final box = Hive.box(_settingsBoxName);
    await box.put('theme_color', color);
  }

  /// 各カードのタップ数を取得します。
  Map<String, int> getCardTapCounts() {
    final box = Hive.box(_settingsBoxName);
    final countsMap = box.get('card_tap_counts', defaultValue: <dynamic, dynamic>{});
    return Map<String, int>.from(countsMap);
  }

  /// 指定されたカードのタップ数をインクリメントします。
  Future<void> incrementCardTapCount(String cardId) async {
    final box = Hive.box(_settingsBoxName);
    final counts = getCardTapCounts();
    counts[cardId] = (counts[cardId] ?? 0) + 1;
    await box.put('card_tap_counts', counts);
  }

  /// カードのタップ統計履歴をクリアします。
  Future<void> clearCardTapCounts() async {
    final box = Hive.box(_settingsBoxName);
    await box.put('card_tap_counts', <String, int>{});
  }

  /// 非表示に設定されているカードのIDリストを取得します。
  List<String> getHiddenCardIds() {
    final box = Hive.box(_settingsBoxName);
    final ids = box.get('hidden_card_ids', defaultValue: <dynamic>[]) as List;
    return List<String>.from(ids);
  }

  /// 非表示にするカードのIDリストを保存します。
  Future<void> saveHiddenCardIds(List<String> ids) async {
    final box = Hive.box(_settingsBoxName);
    await box.put('hidden_card_ids', ids);
  }

  /// 選択されているTTS音声の名前を取得します。
  String? getSelectedTtsVoice() {
    final box = Hive.box(_settingsBoxName);
    return box.get('selected_tts_voice') as String?;
  }

  /// 選択されたTTS音声の名前を保存します。
  Future<void> saveSelectedTtsVoice(String? voiceName) async {
    final box = Hive.box(_settingsBoxName);
    await box.put('selected_tts_voice', voiceName);
  }

  // --- 既存のMoodEntry用メソッド（互換性確保） ---

  /// すべての感情エントリーを取得します（日時の降順）
  List<MoodEntry> getAllEntries() {
    try {
      final box = Hive.box(_moodBoxName);
      final List<MoodEntry> entries = [];

      for (var key in box.keys) {
        final data = box.get(key);
        if (data is Map) {
          entries.add(MoodEntry.fromMap(data));
        }
      }

      entries.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return entries;
    } catch (e) {
      debugPrint('Error getting all entries: $e');
      return [];
    }
  }

  /// 感情エントリーを保存または更新します。
  Future<void> saveEntry(MoodEntry entry) async {
    try {
      final box = Hive.box(_moodBoxName);
      await box.put(entry.id, entry.toMap());
    } catch (e) {
      debugPrint('Error saving entry: $e');
    }
  }

  /// 感情エントリーを削除します。
  Future<void> deleteEntry(String id) async {
    try {
      final box = Hive.box(_moodBoxName);
      await box.delete(id);
    } catch (e) {
      debugPrint('Error deleting entry: $e');
    }
  }

  /// すべての感情エントリーを削除します。
  Future<void> clearAll() async {
    try {
      final box = Hive.box(_moodBoxName);
      await box.clear();
    } catch (e) {
      debugPrint('Error clearing database: $e');
    }
  }
}
