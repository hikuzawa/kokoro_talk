import 'package:flutter_test/flutter_test.dart';
import 'package:kokoro_talk/src/models/card_model.dart';
import 'package:kokoro_talk/src/models/schedule_model.dart';
import 'package:kokoro_talk/src/models/schedule_list_model.dart';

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

  group('ScheduleStepModelのテスト', () {
    test('ScheduleStepModelのインスタンス化とcopyWithが正しく機能すること', () {
      final step = ScheduleStepModel(
        id: 'step_1',
        title: 'てをあらう',
        isCompleted: false,
        imagePath: 'assets/images/wash.png',
      );

      expect(step.id, 'step_1');
      expect(step.title, 'てをあらう');
      expect(step.isCompleted, false);
      expect(step.imagePath, 'assets/images/wash.png');

      final copy = step.copyWith(isCompleted: true);
      expect(copy.id, 'step_1');
      expect(copy.title, 'てをあらう');
      expect(copy.isCompleted, true);
      expect(copy.imagePath, 'assets/images/wash.png');
    });
  });

  group('ScheduleListModelのテスト', () {
    test('ScheduleListModelのインスタンス化とcopyWithが正しく機能すること', () {
      final step1 = ScheduleStepModel(id: 's1', title: '1');
      final step2 = ScheduleStepModel(id: 's2', title: '2');
      final list = ScheduleListModel(
        id: 'list_1',
        title: 'あさのようい',
        steps: [step1, step2],
      );

      expect(list.id, 'list_1');
      expect(list.title, 'あさのようい');
      expect(list.steps.length, 2);

      final step3 = ScheduleStepModel(id: 's3', title: '3');
      final copy = list.copyWith(title: 'よるのようい', steps: [step3]);
      expect(copy.id, 'list_1');
      expect(copy.title, 'よるのようい');
      expect(copy.steps.length, 1);
      expect(copy.steps.first.id, 's3');
    });
  });
}
