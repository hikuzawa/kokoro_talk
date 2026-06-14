/// 感情（ムード）と感謝日記のエントリーを表すモデルクラス。
/// Hiveなどのローカルデータベースにシリアライズして保存するための変換メソッドを含みます。
class MoodEntry {
  /// ユニークな識別子
  final String id;

  /// 記録された日時
  final DateTime timestamp;

  /// 感情の強さ（1.0〜5.0）
  /// 1.0 = とてもネガティブ、5.0 = とてもポジティブ
  final double moodValue;

  /// 感情を表すグラデーション用カラー（Hexカラーコードのリスト、例: ['#FF8A8A', '#FFB3B3']）
  final List<String> moodColors;

  /// 今日感謝した3つのこと
  final List<String> gratitudeNotes;

  /// 自由記述のメモ・日記
  final String note;

  MoodEntry({
    required this.id,
    required this.timestamp,
    required this.moodValue,
    required this.moodColors,
    required this.gratitudeNotes,
    required this.note,
  });

  /// Mapからオブジェクトを復元するファクトリメソッド
  factory MoodEntry.fromMap(Map<dynamic, dynamic> map) {
    return MoodEntry(
      id: map['id'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
      moodValue: (map['moodValue'] as num).toDouble(),
      moodColors: List<String>.from(map['moodColors'] as List),
      gratitudeNotes: List<String>.from(map['gratitudeNotes'] as List),
      note: map['note'] as String? ?? '',
    );
  }

  /// オブジェクトをMapに変換するメソッド
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'moodValue': moodValue,
      'moodColors': moodColors,
      'gratitudeNotes': gratitudeNotes,
      'note': note,
    };
  }

  /// コピー用のヘルパーメソッド（必要に応じて利用）
  MoodEntry copyWith({
    String? id,
    DateTime? timestamp,
    double? moodValue,
    List<String>? moodColors,
    List<String>? gratitudeNotes,
    String? note,
  }) {
    return MoodEntry(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      moodValue: moodValue ?? this.moodValue,
      moodColors: moodColors ?? this.moodColors,
      gratitudeNotes: gratitudeNotes ?? this.gratitudeNotes,
      note: note ?? this.note,
    );
  }
}
