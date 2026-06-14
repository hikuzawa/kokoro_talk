import 'package:flutter_test/flutter_test.dart';
import 'package:kokoro_talk/src/models/mood_entry.dart';

void main() {
  group('MoodEntry Model Tests', () {
    test('toMap() and fromMap() serialization should be consistent', () {
      final now = DateTime.now();
      final originalEntry = MoodEntry(
        id: 'test_123',
        timestamp: now,
        moodValue: 4.2,
        moodColors: ['#ED8936', '#ECC94B'],
        gratitudeNotes: ['美味しいコーヒーを飲んだ', 'バグが直った', '家族と話した'],
        note: '今日は調子が良かった。',
      );

      // Mapに変換
      final map = originalEntry.toMap();

      // Mapから復元
      final restoredEntry = MoodEntry.fromMap(map);

      // 内容が一致していることを検証
      expect(restoredEntry.id, originalEntry.id);
      // ミリ秒精度などの丸めを考慮し、ISO8601文字列に変換して日付を比較
      expect(restoredEntry.timestamp.toIso8601String(), originalEntry.timestamp.toIso8601String());
      expect(restoredEntry.moodValue, originalEntry.moodValue);
      expect(restoredEntry.moodColors, originalEntry.moodColors);
      expect(restoredEntry.gratitudeNotes, originalEntry.gratitudeNotes);
      expect(restoredEntry.note, originalEntry.note);
    });

    test('copyWith() should modify fields correctly', () {
      final entry = MoodEntry(
        id: '1',
        timestamp: DateTime.now(),
        moodValue: 3.0,
        moodColors: ['#FFFFFF'],
        gratitudeNotes: [],
        note: '',
      );

      final updated = entry.copyWith(
        moodValue: 5.0,
        note: '最高の一日',
      );

      expect(updated.id, '1');
      expect(updated.moodValue, 5.0);
      expect(updated.note, '最高の一日');
      expect(updated.moodColors, ['#FFFFFF']);
    });
  });
}
