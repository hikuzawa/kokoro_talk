import 'package:hive/hive.dart';
import 'schedule_model.dart';

part 'schedule_list_model.g.dart';

/// スケジュールリスト全体を管理するHiveモデルクラス。
///
/// [id] ユニークな識別子
/// [title] スケジュールのタイトル（例: 「あさのじゅんび」など）
/// [steps] スケジュールに含まれるステップ一覧
@HiveType(typeId: 2)
class ScheduleListModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final List<ScheduleStepModel> steps;

  ScheduleListModel({
    required this.id,
    required this.title,
    required this.steps,
  });

  ScheduleListModel copyWith({
    String? id,
    String? title,
    List<ScheduleStepModel>? steps,
  }) {
    return ScheduleListModel(
      id: id ?? this.id,
      title: title ?? this.title,
      steps: steps ?? this.steps,
    );
  }
}
