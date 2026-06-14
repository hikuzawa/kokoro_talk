import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/aura_theme.dart';
import '../models/mood_entry.dart';
import '../providers/mood_provider.dart';

/// 感情と感謝事項を記録するインタラクティブな画面。
/// スライダー値の変更時にハプティクス（振動）が走り、リアルタイムに背景グラデーションが変化します。
class RecordScreen extends StatefulWidget {
  final MoodEntry? existingEntry;

  const RecordScreen({super.key, this.existingEntry});

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen> {
  late double _moodValue;
  late List<TextEditingController> _gratitudeControllers;
  late TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _moodValue = widget.existingEntry?.moodValue ?? 3.0;
    
    // 感謝の3つのテキストフィールド初期化
    final existingGratitudes = widget.existingEntry?.gratitudeNotes ?? [];
    _gratitudeControllers = List.generate(3, (index) {
      final text = index < existingGratitudes.length ? existingGratitudes[index] : '';
      return TextEditingController(text: text);
    });

    _noteController = TextEditingController(text: widget.existingEntry?.note ?? '');
  }

  @override
  void dispose() {
    for (var controller in _gratitudeControllers) {
      controller.dispose();
    }
    _noteController.dispose();
    super.dispose();
  }

  // カラーオブジェクトをHex文字列に変換するヘルパー
  String _colorToHex(Color color) {
    return '#${color.value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
  }

  // 保存処理を実行
  void _save(BuildContext context) {
    final moodProvider = Provider.of<MoodProvider>(context, listen: false);

    // テキストフィールドから値を取得
    final gratitudeNotes = _gratitudeControllers
        .map((c) => c.text.trim())
        .where((text) => text.isNotEmpty)
        .toList();
    final note = _noteController.text.trim();

    // 現在の補間されたグラデーションカラーをHex文字列リストに変換
    final colors = AuraTheme.getInterpolatedColors(_moodValue);
    final hexColors = colors.map((c) => _colorToHex(c)).toList();

    // 新規IDまたは既存IDを使用
    final id = widget.existingEntry?.id ?? DateTime.now().millisecondsSinceEpoch.toString();
    final timestamp = widget.existingEntry?.timestamp ?? DateTime.now();

    final entry = MoodEntry(
      id: id,
      timestamp: timestamp,
      moodValue: _moodValue,
      moodColors: hexColors,
      gratitudeNotes: gratitudeNotes,
      note: note,
    );

    moodProvider.addOrUpdateEntry(entry);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final auraColors = AuraTheme.getInterpolatedColors(_moodValue);
    final currentLabel = AuraTheme.moodLabels[_moodValue.round()]!;

    return Scaffold(
      backgroundColor: AuraTheme.background,
      body: Stack(
        children: [
          // 感情に連動した背景の動的グラデーション
          Positioned.fill(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    auraColors.first.withOpacity(0.12),
                    AuraTheme.background,
                  ],
                ),
              ),
            ),
          ),

          // 入力フォームコンテンツ（スクロール可能）
          SafeArea(
            child: Column(
              children: [
                // ヘッダーバー
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, color: AuraTheme.textPrimary, size: 28),
                      ),
                      Text(
                        widget.existingEntry == null ? '心の調律' : '記録を編集',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                      ),
                      IconButton(
                        onPressed: () => _save(context),
                        icon: const Icon(Icons.check, color: AuraTheme.accent, size: 28),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 20),
                        
                        // 今日のムードビジュアル（感情の絵文字とテキスト）
                        Center(
                          child: Column(
                            children: [
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                transitionBuilder: (Widget child, Animation<double> animation) {
                                  return ScaleTransition(scale: animation, child: child);
                                },
                                child: Text(
                                  currentLabel.icon,
                                  key: ValueKey<String>(currentLabel.icon),
                                  style: const TextStyle(fontSize: 68),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                currentLabel.ja,
                                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                currentLabel.en,
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: AuraTheme.textMuted,
                                      letterSpacing: 1.0,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 40),

                        // インタラクティブスライダー（ハプティクス連動）
                        Text(
                          '今の気分をスライドして表現してください',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: AuraTheme.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: auraColors.first,
                            inactiveTrackColor: AuraTheme.surfaceLight,
                            thumbColor: Colors.white,
                            overlayColor: auraColors.first.withOpacity(0.2),
                            valueIndicatorColor: auraColors.first,
                            trackHeight: 8.0,
                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 14.0),
                            overlayShape: const RoundSliderOverlayShape(overlayRadius: 24.0),
                            valueIndicatorShape: const PaddleSliderValueIndicatorShape(),
                            valueIndicatorTextStyle: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          child: Slider(
                            value: _moodValue,
                            min: 1.0,
                            max: 5.0,
                            divisions: 40, // 0.1ステップで細かく表現
                            label: _moodValue.toStringAsFixed(1),
                            onChanged: (newValue) {
                              setState(() {
                                _moodValue = newValue;
                              });
                              // ハプティクスをトリガー
                              context.read<MoodProvider>().triggerHapticFeedback(newValue);
                            },
                          ),
                        ),
                        const SizedBox(height: 40),

                        // 今日感謝した3つのこと（メンタルヘルスの定番）
                        Text(
                          '今日、感謝している3つのこと (3 Good Things)',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 12),
                        ...List.generate(3, (index) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12.0),
                            child: TextField(
                              controller: _gratitudeControllers[index],
                              style: const TextStyle(color: AuraTheme.textPrimary, fontSize: 15),
                              decoration: InputDecoration(
                                prefixIcon: Container(
                                  padding: const EdgeInsets.all(12),
                                  child: Text(
                                    '${index + 1}',
                                    style: const TextStyle(
                                      color: AuraTheme.accent,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                hintText: '感謝したことや良かったこと...',
                                hintStyle: const TextStyle(color: AuraTheme.textMuted),
                                filled: true,
                                fillColor: AuraTheme.surface,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(color: Color(0xFF262635)),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(color: Color(0xFF20202A)),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide(color: auraColors.first.withOpacity(0.6), width: 1.5),
                                ),
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 24),

                        // 自由記入の日記エリア
                        Text(
                          '自由なメモ・日記 (オプショナル)',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _noteController,
                          maxLines: 5,
                          style: const TextStyle(color: AuraTheme.textPrimary, fontSize: 15, height: 1.4),
                          decoration: InputDecoration(
                            hintText: '心に浮かんだ考え、気分の理由などを自由に書き留めてください...',
                            hintStyle: const TextStyle(color: AuraTheme.textMuted),
                            filled: true,
                            fillColor: AuraTheme.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20),
                              borderSide: const BorderSide(color: Color(0xFF262635)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20),
                              borderSide: const BorderSide(color: Color(0xFF20202A)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20),
                              borderSide: BorderSide(color: auraColors.first.withOpacity(0.6), width: 1.5),
                            ),
                          ),
                        ),
                        const SizedBox(height: 40),

                        // 保存ボタン（最下部）
                        ElevatedButton(
                          onPressed: () => _save(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white.withOpacity(0.06),
                            shadowColor: Colors.transparent,
                            side: BorderSide(color: auraColors.first.withOpacity(0.4), width: 1),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            '調律を保存する',
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),
                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
