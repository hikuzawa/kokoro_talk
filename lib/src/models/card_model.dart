import 'package:hive/hive.dart';

part 'card_model.g.dart';

/// 絵カード情報を管理するHiveモデルクラス。
///
/// [id] ユニークな識別子
/// [name] カードの表示名
/// [imagePath] アセットまたはローカルファイルのパス
/// [category] カテゴリ（例: きもち、たべもの、あくしょん、ばしょ）
/// [isPreset] プリセットカードかどうか（編集不可・削除不可の判定用）
@HiveType(typeId: 0)
class CardModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final String imagePath;

  @HiveField(3)
  final String category;

  @HiveField(4)
  final bool isPreset;

  CardModel({
    required this.id,
    required this.name,
    required this.imagePath,
    required this.category,
    required this.isPreset,
  });

  CardModel copyWith({
    String? id,
    String? name,
    String? imagePath,
    String? category,
    bool? isPreset,
  }) {
    return CardModel(
      id: id ?? this.id,
      name: name ?? this.name,
      imagePath: imagePath ?? this.imagePath,
      category: category ?? this.category,
      isPreset: isPreset ?? this.isPreset,
    );
  }
}
