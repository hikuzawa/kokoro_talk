import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:kokoro_talk/src/models/card_model.dart';
import 'package:kokoro_talk/src/services/storage_service.dart';

void main() {
  // Flutterのバインディング初期化
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storageService;
  late Directory tempDir;

  setUp(() async {
    // テスト用の一時ディレクトリを作成
    tempDir = await Directory.systemTemp.createTemp('kokoro_talk_test_');

    storageService = StorageService();
    await storageService.init(databasePath: tempDir.path);
  });

  tearDown(() async {
    // Hiveのクローズとテスト用ディレクトリの削除
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('StorageServiceのテスト', () {
    test('初期起動時にプリセットカードが自動登録されること', () {
      final cards = storageService.getAllCards();
      expect(cards.isNotEmpty, true);
      
      // カテゴリごとの取得が正しく機能すること
      final feelingCards = storageService.getCardsByCategory('きもち');
      expect(feelingCards.isNotEmpty, true);
      expect(feelingCards.every((c) => c.category == 'きもち'), true);
      
      final foodCards = storageService.getCardsByCategory('たべもの');
      expect(foodCards.isNotEmpty, true);
      expect(foodCards.every((c) => c.category == 'たべもの'), true);
    });

    test('新規絵カードの保存と削除ができること（プリセットは削除不可であること）', () async {
      // 新規カスタムカードの作成
      final newCard = CardModel(
        id: 'user_card_1',
        name: 'カスタムカード',
        imagePath: 'custom/path.png',
        category: 'きもち',
        isPreset: false,
      );

      await storageService.saveCard(newCard);

      final cards = storageService.getAllCards();
      expect(cards.any((c) => c.id == 'user_card_1'), true);

      // ユーザーカスタムカードの削除
      await storageService.deleteCard('user_card_1');
      final cardsAfterDelete = storageService.getAllCards();
      expect(cardsAfterDelete.any((c) => c.id == 'user_card_1'), false);

      // プリセットカードの削除を試みるが、削除されないこと
      final presetId = 'preset_feeling_happy';
      await storageService.deleteCard(presetId);
      final cardsAfterPresetDelete = storageService.getAllCards();
      expect(cardsAfterPresetDelete.any((c) => c.id == presetId), true);
    });

    test('音声速度、ピッチ、ダークモード設定、プレミアムプラン、追加設定が保存・取得できること', () async {
      // デフォルト値の検証
      expect(storageService.getSpeechRate(), 0.5);
      expect(storageService.getSpeechPitch(), 1.0);
      expect(storageService.getDarkMode(), true);
      expect(storageService.isPremium(), false);
      expect(storageService.isAutoRead(), true);
      expect(storageService.isVibrationEnabled(), true);
      expect(storageService.getThemeColor(), 'pastel');

      // 新しい設定値の保存
      await storageService.saveSpeechRate(0.75);
      await storageService.saveSpeechPitch(1.25);
      await storageService.saveDarkMode(false);
      await storageService.savePremium(true);
      await storageService.saveAutoRead(false);
      await storageService.saveVibrationEnabled(false);
      await storageService.saveThemeColor('pastel_pink');

      // 保存された値の検証
      expect(storageService.getSpeechRate(), 0.75);
      expect(storageService.getSpeechPitch(), 1.25);
      expect(storageService.getDarkMode(), false);
      expect(storageService.isPremium(), true);
      expect(storageService.isAutoRead(), false);
      expect(storageService.isVibrationEnabled(), false);
      expect(storageService.getThemeColor(), 'pastel_pink');
    });

    test('タップカウント、非表示カードリスト、選択TTSボイス名が保存・取得・更新できること', () async {
      // 1. デフォルト値の検証
      expect(storageService.getCardTapCounts(), <String, int>{});
      expect(storageService.getHiddenCardIds(), <String>[]);
      expect(storageService.getSelectedTtsVoice(), null);

      // 2. タップカウントのインクリメント
      await storageService.incrementCardTapCount('card_1');
      await storageService.incrementCardTapCount('card_1');
      await storageService.incrementCardTapCount('card_2');
      final counts = storageService.getCardTapCounts();
      expect(counts['card_1'], 2);
      expect(counts['card_2'], 1);

      // 3. タップカウントのクリア
      await storageService.clearCardTapCounts();
      expect(storageService.getCardTapCounts(), <String, int>{});

      // 4. 非表示カードの保存
      await storageService.saveHiddenCardIds(['card_1', 'card_3']);
      expect(storageService.getHiddenCardIds(), ['card_1', 'card_3']);

      // 5. 選択TTSボイスの保存
      await storageService.saveSelectedTtsVoice('ja-jp-x-female-local');
      expect(storageService.getSelectedTtsVoice(), 'ja-jp-x-female-local');
    });
  });
}
