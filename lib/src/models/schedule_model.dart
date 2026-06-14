import 'package:hive/hive.dart';

part 'schedule_model.g.dart';

/// スケジュールの各ステップ情報を管理するHiveモデルクラス。
///
/// [id] ユニークな識別子
/// [title] ステップのタイトル
/// [isCompleted] 完了フラグ
/// [imagePath] オプション画像パス
@HiveType(typeId: 1)
class ScheduleStepModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final bool isCompleted;

  @HiveField(3)
  final String? imagePath;

  ScheduleStepModel({
    required this.id,
    required this.title,
    this.isCompleted = false,
    this.imagePath,
  });

  ScheduleStepModel copyWith({
    String? id,
    String? title,
    bool? isCompleted,
    String? imagePath,
  }) {
    return ScheduleStepModel(
      id: id ?? this.id,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
      imagePath: imagePath ?? this.imagePath,
    );
  }
}
