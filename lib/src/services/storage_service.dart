import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../config/app_config.dart';
import '../models/card_model.dart';

/// アプリ全体の永続化ストレージおよびデータベースの管理サービス。
/// 絵カードと環境設定をHiveで永続化します。
class StorageService {
  static const String _cardBoxName = 'cards_box';
  static const String _settingsBoxName = 'settings_box';

  /// プリセットカードの定義バージョン。
  /// 定義を更新したらこの値を上げると、既存ユーザーにも新しいプリセットが反映されます。
  static const int presetVersion = 2;

  /// カスタムカードの画像を保存するディレクトリ（アプリのドキュメント領域配下）。
  Directory? _imagesDir;

  /// カスタムカード画像の保存先ディレクトリ。init() 後に利用できます。
  Directory? get imagesDir => _imagesDir;

  /// Hiveデータベースの初期化と各モデルのアダプター登録を行います。
  /// [databasePath] が指定された場合は、テスト用途などのために Hive.init(path) を使用します。
  Future<void> init({String? databasePath}) async {
    if (databasePath != null) {
      Hive.init(databasePath);
      _imagesDir = Directory('$databasePath/card_images');
    } else {
      await Hive.initFlutter();
      try {
        final docsDir = await getApplicationDocumentsDirectory();
        _imagesDir = Directory('${docsDir.path}/card_images');
      } catch (e) {
        debugPrint('Failed to resolve documents directory: $e');
      }
    }

    try {
      if (_imagesDir != null && !await _imagesDir!.exists()) {
        await _imagesDir!.create(recursive: true);
      }
    } catch (e) {
      debugPrint('Failed to create card image directory: $e');
    }

    // 重複登録を避けるため、未登録の場合のみアダプターを登録
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(CardModelAdapter());
    }

    // 各データ用ボックスをオープン
    await Hive.openBox<CardModel>(_cardBoxName);
    await Hive.openBox(_settingsBoxName);

    // プリセット絵カードの登録・更新
    await _syncPresetCards();
  }

  /// カスタムカードの画像ファイルを「相対参照」に変換した保存用パスへ解決します。
  ///
  /// 端末のアプリ領域の絶対パスはOSアップデートやアプリ再インストールで変わるため、
  /// `local:ファイル名` の形式で保存し、表示時にこのメソッドで実体パスへ復元します。
  /// 旧バージョンで保存された絶対パスもそのまま解決できます。
  String? resolveImagePath(String storedPath) {
    if (storedPath.startsWith('local:')) {
      final dir = _imagesDir;
      if (dir == null) return null;
      return '${dir.path}/${storedPath.substring(6)}';
    }
    return storedPath;
  }

  /// 選択された画像をアプリ専用ディレクトリへコピーし、保存用の `local:` パスを返します。
  Future<String> persistCardImage(String sourcePath) async {
    final dir = _imagesDir;
    if (dir == null) return sourcePath;

    final ext = sourcePath.contains('.') ? sourcePath.split('.').last.toLowerCase() : 'jpg';
    final fileName = 'card_${DateTime.now().millisecondsSinceEpoch}.$ext';
    final destination = File('${dir.path}/$fileName');
    await File(sourcePath).copy(destination.path);
    return 'local:$fileName';
  }

  /// カスタムカードに紐づく画像ファイルを削除します（存在しない場合は何もしません）。
  ///
  /// 削除に失敗しても孤立ファイルが残るだけなので、例外は握り潰します。
  Future<void> _deleteCardImage(String storedPath) async {
    if (!storedPath.startsWith('local:')) return;
    try {
      final resolved = resolveImagePath(storedPath);
      if (resolved == null) return;
      final file = File(resolved);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      debugPrint('Failed to delete card image: $e');
    }
  }

  /// プリセット絵カードの定義。
  ///
  /// 画像アセットではなく絵文字で表現することで、1枚ごとに見た目がはっきり異なり、
  /// アプリ本体のサイズも増やさずに済みます。
  static const List<Map<String, String>> presetCardDefinitions = [
    // カテゴリ: きほん（AACの中核語彙。要求・拒否・応答の基本）
    {'id': 'preset_basic_yes', 'name': 'はい', 'emoji': '⭕', 'category': 'きほん'},
    {'id': 'preset_basic_no', 'name': 'いや', 'emoji': '❌', 'category': 'きほん'},
    {'id': 'preset_basic_help', 'name': 'たすけて', 'emoji': '🙋', 'category': 'きほん'},
    {'id': 'preset_basic_want', 'name': 'ちょうだい', 'emoji': '🤲', 'category': 'きほん'},
    {'id': 'preset_basic_more', 'name': 'もっと', 'emoji': '➕', 'category': 'きほん'},
    {'id': 'preset_basic_finish', 'name': 'おわり', 'emoji': '🏁', 'category': 'きほん'},
    {'id': 'preset_basic_wait', 'name': 'まって', 'emoji': '✋', 'category': 'きほん'},
    {'id': 'preset_basic_thanks', 'name': 'ありがとう', 'emoji': '🙏', 'category': 'きほん'},

    // カテゴリ: きもち
    {'id': 'preset_feeling_happy', 'name': 'うれしい', 'emoji': '😊', 'category': 'きもち'},
    {'id': 'preset_feeling_sad', 'name': 'かなしい', 'emoji': '😢', 'category': 'きもち'},
    {'id': 'preset_feeling_angry', 'name': 'おこる', 'emoji': '😠', 'category': 'きもち'},
    {'id': 'preset_feeling_tired', 'name': 'つかれた', 'emoji': '🥱', 'category': 'きもち'},
    {'id': 'preset_feeling_scared', 'name': 'こわい', 'emoji': '😨', 'category': 'きもち'},
    {'id': 'preset_feeling_pain', 'name': 'いたい', 'emoji': '🤕', 'category': 'きもち'},
    {'id': 'preset_feeling_fun', 'name': 'たのしい', 'emoji': '🥳', 'category': 'きもち'},
    {'id': 'preset_feeling_like', 'name': 'すき', 'emoji': '💖', 'category': 'きもち'},

    // カテゴリ: たべもの
    {'id': 'preset_food_rice', 'name': 'ごはん', 'emoji': '🍚', 'category': 'たべもの'},
    {'id': 'preset_food_water', 'name': 'おみず', 'emoji': '💧', 'category': 'たべもの'},
    {'id': 'preset_food_apple', 'name': 'りんご', 'emoji': '🍎', 'category': 'たべもの'},
    {'id': 'preset_food_milk', 'name': 'ぎゅうにゅう', 'emoji': '🥛', 'category': 'たべもの'},
    {'id': 'preset_food_bread', 'name': 'ぱん', 'emoji': '🍞', 'category': 'たべもの'},
    {'id': 'preset_food_snack', 'name': 'おかし', 'emoji': '🍪', 'category': 'たべもの'},
    {'id': 'preset_food_juice', 'name': 'ジュース', 'emoji': '🧃', 'category': 'たべもの'},
    {'id': 'preset_food_fruit', 'name': 'くだもの', 'emoji': '🍌', 'category': 'たべもの'},

    // カテゴリ: あくしょん
    {'id': 'preset_action_toilet', 'name': 'トイレ', 'emoji': '🚽', 'category': 'あくしょん'},
    {'id': 'preset_action_sleep', 'name': 'ねる', 'emoji': '😴', 'category': 'あくしょん'},
    {'id': 'preset_action_play', 'name': 'あそぶ', 'emoji': '🧸', 'category': 'あくしょん'},
    {'id': 'preset_action_cleanup', 'name': 'かたづけ', 'emoji': '🧹', 'category': 'あくしょん'},
    {'id': 'preset_action_eat', 'name': 'たべる', 'emoji': '🍽️', 'category': 'あくしょん'},
    {'id': 'preset_action_wash', 'name': 'てをあらう', 'emoji': '🧼', 'category': 'あくしょん'},
    {'id': 'preset_action_go', 'name': 'いく', 'emoji': '🚶', 'category': 'あくしょん'},
    {'id': 'preset_action_read', 'name': 'えほん', 'emoji': '📖', 'category': 'あくしょん'},

    // カテゴリ: ばしょ
    {'id': 'preset_place_home', 'name': 'いえ', 'emoji': '🏠', 'category': 'ばしょ'},
    {'id': 'preset_place_school', 'name': 'がっこう', 'emoji': '🏫', 'category': 'ばしょ'},
    {'id': 'preset_place_park', 'name': 'こうえん', 'emoji': '🏞️', 'category': 'ばしょ'},
    {'id': 'preset_place_room', 'name': 'おへや', 'emoji': '🛏️', 'category': 'ばしょ'},
    {'id': 'preset_place_shop', 'name': 'おみせ', 'emoji': '🏪', 'category': 'ばしょ'},
    {'id': 'preset_place_hospital', 'name': 'びょういん', 'emoji': '🏥', 'category': 'ばしょ'},
    {'id': 'preset_place_car', 'name': 'くるま', 'emoji': '🚗', 'category': 'ばしょ'},
    {'id': 'preset_place_outside', 'name': 'そと', 'emoji': '🌳', 'category': 'ばしょ'},
  ];

  /// プリセット絵カードを登録・更新します。
  ///
  /// [presetVersion] が上がったときだけ書き込むため、通常起動時のコストはほぼゼロです。
  /// ユーザーが作成したカスタムカードには一切触れません。
  Future<void> _syncPresetCards() async {
    final cardBox = Hive.box<CardModel>(_cardBoxName);
    final settingsBox = Hive.box(_settingsBoxName);

    final storedVersion = settingsBox.get('preset_version', defaultValue: 0) as int;
    if (storedVersion >= presetVersion && cardBox.isNotEmpty) return;

    final validIds = <String>{};
    for (final def in presetCardDefinitions) {
      final id = def['id']!;
      validIds.add(id);
      await cardBox.put(
        id,
        CardModel(
          id: id,
          name: def['name']!,
          imagePath: 'emoji:${def['emoji']!}',
          category: def['category']!,
          isPreset: true,
        ),
      );
    }

    // 定義から外れた古いプリセットカードを削除（カスタムカードは対象外）
    final staleIds = cardBox.values
        .where((c) => c.isPreset && !validIds.contains(c.id))
        .map((c) => c.id)
        .toList();
    for (final id in staleIds) {
      await cardBox.delete(id);
    }

    await settingsBox.put('preset_version', presetVersion);
  }

  // --- 絵カード (CardModel) 関連の操作 ---

  /// プリセットカードの表示順（[presetCardDefinitions] の並び）。
  static final Map<String, int> _presetOrder = {
    for (var i = 0; i < presetCardDefinitions.length; i++)
      presetCardDefinitions[i]['id']!: i,
  };

  /// カードの表示順を決めます。
  ///
  /// Hiveの `box.values` は登録順を保証しないため、明示的に並べ替えます。
  /// 絵カードは位置が変わると子どもが混乱するため、順序の安定は重要です。
  /// プリセットを定義順に並べ、そのあとにカスタムカードをID順（＝作成順）で並べます。
  int _compareCards(CardModel a, CardModel b) {
    final orderA = _presetOrder[a.id];
    final orderB = _presetOrder[b.id];

    if (orderA != null && orderB != null) return orderA.compareTo(orderB);
    if (orderA != null) return -1; // プリセットが先
    if (orderB != null) return 1;
    return a.id.compareTo(b.id); // カスタム同士は作成順（IDに作成時刻を含む）
  }

  /// すべての絵カードを表示順で取得します。
  List<CardModel> getAllCards() {
    final box = Hive.box<CardModel>(_cardBoxName);
    return box.values.toList()..sort(_compareCards);
  }

  /// カテゴリ別の絵カードを表示順で取得します。
  List<CardModel> getCardsByCategory(String category) {
    final box = Hive.box<CardModel>(_cardBoxName);
    return box.values.where((card) => card.category == category).toList()
      ..sort(_compareCards);
  }

  /// 絵カードを保存（追加または更新）します。
  Future<void> saveCard(CardModel card) async {
    final box = Hive.box<CardModel>(_cardBoxName);
    await box.put(card.id, card);
  }

  /// 絵カードを削除します（プリセットカードは削除できないように保護します）。
  /// 写真から作成したカードの場合は、実体の画像ファイルもあわせて削除します。
  Future<void> deleteCard(String id) async {
    final box = Hive.box<CardModel>(_cardBoxName);
    final card = box.get(id);
    if (card != null && !card.isPreset) {
      await box.delete(id);
      await _deleteCardImage(card.imagePath);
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

  /// プレミアム（買い切り）を購入済みか（デフォルト: false）
  bool isPremium() {
    // 撮影用ビルドでのみ解放状態にする（通常ビルドでは常に false）
    if (AppConfig.screenshotMode) return true;
    final box = Hive.box(_settingsBoxName);
    return box.get('is_premium', defaultValue: false) as bool;
  }

  /// プレミアムの購入状態を保存します。
  Future<void> savePremium(bool isPremium) async {
    final box = Hive.box(_settingsBoxName);
    await box.put('is_premium', isPremium);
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

  /// 保護者確認後の設定画面を開いた累計回数を取得します。
  int getSettingsOpenCount() {
    final box = Hive.box(_settingsBoxName);
    return (box.get('settings_open_count', defaultValue: 0) as num).toInt();
  }

  /// 保護者確認後の設定画面を開いた回数を1増やして返します。
  Future<int> incrementSettingsOpenCount() async {
    final box = Hive.box(_settingsBoxName);
    final next = getSettingsOpenCount() + 1;
    await box.put('settings_open_count', next);
    return next;
  }

  /// レビュー依頼ダイアログを最後に要求したエポックミリ秒を取得します。
  int getReviewLastRequestedMs() {
    final box = Hive.box(_settingsBoxName);
    return (box.get('review_last_requested_ms', defaultValue: 0) as num).toInt();
  }

  /// レビュー依頼ダイアログを最後に要求したエポックミリ秒を保存します。
  Future<void> saveReviewLastRequestedMs(int epochMs) async {
    final box = Hive.box(_settingsBoxName);
    await box.put('review_last_requested_ms', epochMs);
  }
}
