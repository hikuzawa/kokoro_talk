import 'package:flutter_test/flutter_test.dart';
import 'package:kokoro_talk/src/models/card_model.dart';

void main() {
  group('CardModelのテスト', () {
    test('CardModelのインスタンス化とcopyWithが正しく機能すること', () {
      final card = CardModel(
        id: '1',
        name: 'ごはん',
        imagePath: 'assets/images/preset/rice.png',
        category: 'たべもの',
        isPreset: true,
      );

      expect(card.id, '1');
      expect(card.name, 'ごはん');
      expect(card.imagePath, 'assets/images/preset/rice.png');
      expect(card.category, 'たべもの');
      expect(card.isPreset, true);

      final copy = card.copyWith(name: 'おみず', isPreset: false);
      expect(copy.id, '1');
      expect(copy.name, 'おみず');
      expect(copy.imagePath, 'assets/images/preset/rice.png');
      expect(copy.category, 'たべもの');
      expect(copy.isPreset, false);
    });
  });
}
