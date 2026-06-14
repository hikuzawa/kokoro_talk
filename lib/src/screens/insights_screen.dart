import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../theme/aura_theme.dart';
import '../models/mood_entry.dart';
import '../providers/mood_provider.dart';
import 'record_screen.dart';

/// 過去の気分履歴の閲覧と、感情推移をグラフ化したインサイト画面。
/// 外部のパッケージに依存せず、CustomPaintを使用した美しいグラデーション付きの折れ線グラフを自作しています。
class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  // Hex文字列からColorオブジェクトへの逆変換ヘルパー
  Color _hexToColor(String hex) {
    try {
      return Color(int.parse(hex.replaceFirst('#', '0xFF')));
    } catch (_) {
      return AuraTheme.accent;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AuraTheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios_new, color: AuraTheme.textPrimary, size: 20),
        ),
        title: Text(
          '心のインサイト',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
        ),
        centerTitle: true,
      ),
      body: Consumer<MoodProvider>(
        builder: (context, moodProvider, child) {
          final entries = moodProvider.entries;

          if (moodProvider.isLoading) {
            return const Center(child: CircularProgressIndicator(color: AuraTheme.accent));
          }

          if (entries.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('🧘', style: TextStyle(fontSize: 64)),
                    const SizedBox(height: 20),
                    Text(
                      'まだ記録がありません',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '日々の感情を記録することで、ここにあなたの心のバイオリズムが描かれます。',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AuraTheme.textMuted),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          // グラフ表示用の直近7日間のデータを抽出（反転して日付順にする）
          final chartEntries = entries.take(7).toList().reversed.toList();

          return ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
            children: [
              // 1. 推移グラフセクション
              Text(
                '気分の変動（直近の記録）',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 16),
              Container(
                height: 220,
                padding: const EdgeInsets.only(top: 24, right: 16, left: 8, bottom: 8),
                decoration: AuraTheme.cardDecoration,
                child: chartEntries.length < 2
                    ? const Center(
                        child: Text(
                          '2回以上記録すると、グラフが表示されます',
                          style: TextStyle(color: AuraTheme.textSecondary, fontSize: 13),
                        ),
                      )
                    : CustomPaint(
                        painter: MoodChartPainter(chartEntries),
                        child: Container(),
                      ),
              ),
              const SizedBox(height: 32),

              // 2. 履歴タイムラインセクション
              Text(
                '調律の履歴',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 16),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: entries.length,
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  final colors = entry.moodColors.map((hex) => _hexToColor(hex)).toList();
                  final moodLabel = AuraTheme.moodLabels[entry.moodValue.round()]!;
                  final dateStr = DateFormat('M月d日 (E) HH:mm', 'ja_JP').format(entry.timestamp);

                  return Dismissible(
                    key: Key(entry.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20.0),
                      margin: const EdgeInsets.only(bottom: 16.0),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withOpacity(0.8),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
                    ),
                    confirmDismiss: (direction) async {
                      // 削除前の簡単な確認ダイアログ
                      return await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: AuraTheme.surface,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              title: const Text('記録の削除', style: TextStyle(color: Colors.white)),
                              content: const Text('この日の記録を削除してもよろしいですか？', style: TextStyle(color: AuraTheme.textSecondary)),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('キャンセル', style: TextStyle(color: AuraTheme.textMuted)),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text('削除', style: TextStyle(color: Colors.redAccent)),
                                ),
                              ],
                            ),
                          ) ??
                          false;
                    },
                    onDismissed: (direction) {
                      moodProvider.removeEntry(entry.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('記録を削除しました'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 16.0),
                      decoration: AuraTheme.cardDecoration,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Theme(
                          data: Theme.of(context).copyWith(
                            dividerColor: Colors.transparent,
                            unselectedWidgetColor: AuraTheme.textSecondary,
                            colorScheme: const ColorScheme.dark(primary: AuraTheme.accent),
                          ),
                          child: ExpansionTile(
                            leading: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(colors: colors),
                                boxShadow: [
                                  BoxShadow(
                                    color: colors.first.withOpacity(0.3),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  moodLabel.icon,
                                  style: const TextStyle(fontSize: 22),
                                ),
                              ),
                            ),
                            title: Text(
                              dateStr,
                              style: const TextStyle(
                                color: AuraTheme.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                            subtitle: Text(
                              '気分: ${entry.moodValue.toStringAsFixed(1)} — ${moodLabel.ja}',
                              style: const TextStyle(
                                color: AuraTheme.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            childrenPadding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
                            children: [
                              // 感謝リストの表示
                              if (entry.gratitudeNotes.isNotEmpty) ...[
                                Row(
                                  children: [
                                    const Icon(Icons.favorite, color: Colors.redAccent, size: 16),
                                    const SizedBox(width: 8),
                                    Text(
                                      '今日感謝したこと',
                                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                            color: AuraTheme.accent,
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                ...entry.gratitudeNotes.map((note) => Padding(
                                      padding: const EdgeInsets.only(bottom: 8.0, left: 8.0),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text('• ', style: TextStyle(color: AuraTheme.accent, fontWeight: FontWeight.bold)),
                                          Expanded(
                                            child: Text(
                                              note,
                                              style: const TextStyle(color: AuraTheme.textPrimary, fontSize: 14),
                                            ),
                                          ),
                                        ],
                                      ),
                                    )),
                                const SizedBox(height: 16),
                              ],

                              // メモ・日記の表示
                              if (entry.note.isNotEmpty) ...[
                                Row(
                                  children: [
                                    const Icon(Icons.notes, color: Colors.blueAccent, size: 16),
                                    const SizedBox(width: 8),
                                    Text(
                                      '日記・メモ',
                                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                            color: Colors.blueAccent,
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AuraTheme.surfaceLight,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    entry.note,
                                    style: const TextStyle(
                                      color: AuraTheme.textPrimary,
                                      fontSize: 14,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],

                              // 編集ボタン
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => RecordScreen(existingEntry: entry),
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.edit_outlined, size: 16, color: AuraTheme.textSecondary),
                                    label: const Text('編集', style: TextStyle(color: AuraTheme.textSecondary, fontSize: 13)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
            ],
          );
        },
      ),
    );
  }
}

/// 直近の感情履歴から美しくグラデーションされた推移線グラフを自作描画するPainterクラス
class MoodChartPainter extends CustomPainter {
  final List<MoodEntry> entries;

  MoodChartPainter(this.entries);

  @override
  void paint(Canvas canvas, Size size) {
    if (entries.length < 2) return;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..style = PaintingStyle.fill;

    final gridPaint = Paint()
      ..color = const Color(0xFF262635).withOpacity(0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
    );

    // 縦軸（気分値 1.0〜5.0）と横軸（各データインデックス）の座標計算用
    const double paddingLeft = 16.0;
    const double paddingRight = 8.0;
    final double chartWidth = size.width - paddingLeft - paddingRight;
    final double chartHeight = size.height - 20;

    // グリッド線とラベルの描画（感情値 1.0, 3.0, 5.0 の基準線）
    final List<double> gridLevels = [1.0, 3.0, 5.0];
    final List<String> levelLabels = ['Min', 'Mid', 'Max'];

    for (int i = 0; i < gridLevels.length; i++) {
      final double level = gridLevels[i];
      final double y = chartHeight - ((level - 1.0) / 4.0) * chartHeight;

      // ガイドライン
      canvas.drawLine(
        Offset(paddingLeft, y),
        Offset(paddingLeft + chartWidth, y),
        gridPaint,
      );

      // 左側の文字ラベル
      textPainter.text = TextSpan(
        text: levelLabels[i],
        style: const TextStyle(
          color: AuraTheme.textMuted,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(0, y - textPainter.height / 2),
      );
    }

    // 各データ点の座標を求める
    final List<Offset> points = [];
    final double stepX = chartWidth / (entries.length - 1);

    for (int i = 0; i < entries.length; i++) {
      final double x = paddingLeft + i * stepX;
      final double y = chartHeight - ((entries[i].moodValue - 1.0) / 4.0) * chartHeight;
      points.add(Offset(x, y));
    }

    // チャート全体のメイングラデーションを取得
    final gradient = LinearGradient(
      colors: [
        _hexToColor(entries.last.moodColors.first),
        _hexToColor(entries.first.moodColors.first),
      ],
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
    );

    final rect = Rect.fromLTWH(paddingLeft, 0, chartWidth, chartHeight);
    paint.shader = gradient.createShader(rect);

    // 折れ線の描画パス（スムーズな曲線をベジェ曲線で描く）
    final path = Path();
    path.moveTo(points.first.dx, points.first.dy);

    for (int i = 0; i < points.length - 1; i++) {
      final p1 = points[i];
      final p2 = points[i + 1];
      // 制御点を計算してスムーズに繋ぐ
      final controlPoint1 = Offset(p1.dx + (p2.dx - p1.dx) / 2, p1.dy);
      final controlPoint2 = Offset(p1.dx + (p2.dx - p1.dx) / 2, p2.dy);
      path.cubicTo(controlPoint1.dx, controlPoint1.dy, controlPoint2.dx, controlPoint2.dy, p2.dx, p2.dy);
    }

    // 線の描画
    canvas.drawPath(path, paint);

    // ラインの下部の塗りつぶし領域（エリアグラデーション）の作成
    final fillPath = Path.from(path);
    fillPath.lineTo(points.last.dx, chartHeight);
    fillPath.lineTo(points.first.dx, chartHeight);
    fillPath.close();

    final fillGradient = LinearGradient(
      colors: [
        _hexToColor(entries.last.moodColors.first).withOpacity(0.25),
        _hexToColor(entries.first.moodColors.first).withOpacity(0.01),
      ],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
    fillPaint.shader = fillGradient.createShader(Rect.fromLTRB(paddingLeft, 0, paddingLeft + chartWidth, chartHeight));
    canvas.drawPath(fillPath, fillPaint);

    // 各点に光沢のある丸ポチを描画
    final dotPaint = Paint()..style = PaintingStyle.fill;
    final dotStrokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = AuraTheme.background;

    for (int i = 0; i < points.length; i++) {
      final pt = points[i];
      final Color ptColor = _hexToColor(entries[i].moodColors.first);
      
      // 内側の丸
      dotPaint.color = ptColor;
      canvas.drawCircle(pt, 5.0, dotPaint);
      
      // 外側の縁取り
      canvas.drawCircle(pt, 5.0, dotStrokePaint);
    }
  }

  Color _hexToColor(String hex) {
    try {
      return Color(int.parse(hex.replaceFirst('#', '0xFF')));
    } catch (_) {
      return AuraTheme.accent;
    }
  }

  @override
  bool shouldRepaint(covariant MoodChartPainter oldDelegate) {
    return oldDelegate.entries != entries;
  }
}
