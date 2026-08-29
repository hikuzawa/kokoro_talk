import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

import 'test_support.dart';
import 'package:hive/hive.dart';
import 'package:kokoro_talk/src/models/card_model.dart';
import 'package:kokoro_talk/src/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storageService;
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('kokoro_preset_test_');
    storageService = StorageService();
    await storageService.init(databasePath: tempDir.path);
  });

  tearDown(() async {
    await Hive.close();
    await removeTempDir(tempDir);
  });

  group('プリセットカードの定義', () {
    test('すべてのプリセットが一意のIDと絵文字を持つこと', () {
      final defs = StorageService.presetCardDefinitions;
      final ids = defs.map((d) => d['id']!).toSet();
      expect(ids.length, defs.length, reason: 'プリセットIDが重複しています');

      for (final def in defs) {
        expect(def['name']!.isNotEmpty, true);
        expect(def['emoji']!.isNotEmpty, true, reason: '${def['id']} に絵文字がありません');
        expect(def['category']!.isNotEmpty, true);
      }
    });

    test('同一カテゴリ内で絵文字が重複しないこと（カードを見分けられること）', () {
      final byCategory = <String, List<String>>{};
      for (final def in StorageService.presetCardDefinitions) {
        byCategory.putIfAbsent(def['category']!, () => []).add(def['emoji']!);
      }

      byCategory.forEach((category, emojis) {
        expect(
          emojis.toSet().length,
          emojis.length,
          reason: 'カテゴリ「$category」に同じ絵文字のカードがあります',
        );
      });
    });

    test('登録されたプリセットがすべて emoji: 形式で保存されること', () {
      final presets = storageService.getAllCards().where((c) => c.isPreset).toList();

      expect(presets.length, StorageService.presetCardDefinitions.length);
      for (final card in presets) {
        expect(
          card.imagePath.startsWith('emoji:'),
          true,
          reason: '${card.id} が絵文字カードになっていません: ${card.imagePath}',
        );
        expect(card.imagePath.length > 'emoji:'.length, true);
      }
    });

    test('AACの中核語彙「きほん」カテゴリが用意されていること', () {
      final basics = storageService.getCardsByCategory('きほん');
      final names = basics.map((c) => c.name).toSet();

      expect(basics.isNotEmpty, true);
      for (final required in ['はい', 'いや', 'たすけて', 'もっと', 'おわり']) {
        expect(names.contains(required), true, reason: '「$required」がありません');
      }
    });
  });

  group('カードの表示順', () {
    test('プリセットが定義順に並ぶこと（Hiveの登録順に依存しないこと）', () {
      final expected = StorageService.presetCardDefinitions
          .map((d) => d['id']!)
          .toList();
      final actual = storageService
          .getAllCards()
          .where((c) => c.isPreset)
          .map((c) => c.id)
          .toList();

      expect(actual, expected);
    });

    test('「きほん」の先頭が「はい」であること', () {
      final basics = storageService.getCardsByCategory('きほん');
      expect(basics.first.name, 'はい');
    });

    test('カスタムカードはプリセットの後ろに作成順で並ぶこと', () async {
      await storageService.saveCard(CardModel(
        id: 'custom_card_200',
        name: 'あとの',
        imagePath: 'emoji:🅱️',
        category: 'きほん',
        isPreset: false,
      ));
      await storageService.saveCard(CardModel(
        id: 'custom_card_100',
        name: 'さきの',
        imagePath: 'emoji:🅰️',
        category: 'きほん',
        isPreset: false,
      ));

      final basics = storageService.getCardsByCategory('きほん');
      final presetCount = StorageService.presetCardDefinitions
          .where((d) => d['category'] == 'きほん')
          .length;

      expect(basics.length, presetCount + 2);
      expect(basics[presetCount].id, 'custom_card_100');
      expect(basics[presetCount + 1].id, 'custom_card_200');
      expect(basics.take(presetCount).every((c) => c.isPreset), true);
    });
  });

  group('プリセットの更新（マイグレーション）', () {
    test('プリセット定義が更新されても、カスタムカードは削除されないこと', () async {
      final custom = CardModel(
        id: 'custom_card_1',
        name: 'おちゃ',
        imagePath: 'emoji:🍵',
        category: 'たべもの',
        isPreset: false,
      );
      await storageService.saveCard(custom);

      // 旧バージョンのプリセットが残っている状態を再現して再初期化する
      final settingsBox = Hive.box('settings_box');
      await settingsBox.put('preset_version', 0);
      final cardBox = Hive.box<CardModel>('cards_box');
      await cardBox.put(
        'preset_obsolete_card',
        CardModel(
          id: 'preset_obsolete_card',
          name: 'ふるいカード',
          imagePath: 'assets/images/preset/old.png',
          category: 'きもち',
          isPreset: true,
        ),
      );

      await Hive.close();
      final reopened = StorageService();
      await reopened.init(databasePath: tempDir.path);

      final cards = reopened.getAllCards();
      expect(cards.any((c) => c.id == 'custom_card_1'), true, reason: 'カスタムカードが消えました');
      expect(cards.any((c) => c.id == 'preset_obsolete_card'), false,
          reason: '定義から外れた古いプリセットが残っています');
      expect(reopened.getAllCards().where((c) => c.isPreset).length,
          StorageService.presetCardDefinitions.length);
    });
  });

  group('カスタムカードの画像の永続化', () {
    test('選択した画像がアプリ領域へコピーされ、相対参照で解決できること', () async {
      // image_picker のキャッシュ相当の一時ファイルを用意する
      final sourceDir = await Directory.systemTemp.createTemp('kokoro_pick_');
      final source = File('${sourceDir.path}/picked.jpg');
      await source.writeAsBytes([1, 2, 3, 4]);

      final storedPath = await storageService.persistCardImage(source.path);
      expect(storedPath.startsWith('local:'), true);

      // 元ファイル（キャッシュ）が消えても表示できること
      await source.delete();
      await sourceDir.delete(recursive: true);

      final resolved = storageService.resolveImagePath(storedPath);
      expect(resolved, isNotNull);
      expect(await File(resolved!).exists(), true);
      expect(await File(resolved).readAsBytes(), [1, 2, 3, 4]);
    });

    test('カード削除時に画像ファイルも削除されること', () async {
      final sourceDir = await Directory.systemTemp.createTemp('kokoro_pick2_');
      final source = File('${sourceDir.path}/picked.png');
      await source.writeAsBytes([9, 9]);

      final storedPath = await storageService.persistCardImage(source.path);
      final card = CardModel(
        id: 'custom_card_img',
        name: 'しゃしん',
        imagePath: storedPath,
        category: 'ばしょ',
        isPreset: false,
      );
      await storageService.saveCard(card);

      final resolved = storageService.resolveImagePath(storedPath)!;
      expect(await File(resolved).exists(), true);

      await storageService.deleteCard(card.id);

      expect(await File(resolved).exists(), false, reason: '画像ファイルが残っています');
      await sourceDir.delete(recursive: true);
    });

    test('旧バージョンの絶対パス保存もそのまま解決できること', () {
      const absolutePath = '/data/user/0/app/files/legacy.jpg';
      expect(storageService.resolveImagePath(absolutePath), absolutePath);
    });
  });
}
