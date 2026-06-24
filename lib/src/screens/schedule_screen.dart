import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/schedule_list_model.dart';
import '../models/schedule_model.dart';
import '../services/storage_service.dart';

/// 視覚的スケジュール画面。
/// 縦並びのタスクステップ、完了時の半透明化・チェックマーク、および全完了時のお祝いダイアログをサポートします。
class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  late StorageService _storageService;
  List<ScheduleListModel> _scheduleLists = [];
  ScheduleListModel? _currentScheduleList;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSchedules();
    });
  }

  /// スケジュールデータを読み込み、空の場合は初期プリセットを作成します。
  Future<void> _loadSchedules() async {
    _storageService = Provider.of<StorageService>(context, listen: false);
    final lists = _storageService.getAllScheduleLists();
    
    if (lists.isEmpty) {
      // プリセットデータの作成
      final List<ScheduleListModel> presets = [
        ScheduleListModel(
          id: 'preset_schedule_handwash',
          title: 'てあらい',
          steps: [
            ScheduleStepModel(id: 'hw_1', title: 'そでを まくる', isCompleted: false),
            ScheduleStepModel(id: 'hw_2', title: 'おみずを だす', isCompleted: false),
            ScheduleStepModel(id: 'hw_3', title: 'せっけんを つける', isCompleted: false),
            ScheduleStepModel(id: 'hw_4', title: 'てをごしごし あらう', isCompleted: false),
            ScheduleStepModel(id: 'hw_5', title: 'おみずで ながす', isCompleted: false),
            ScheduleStepModel(id: 'hw_6', title: 'タオルで ふく', isCompleted: false),
          ],
        ),
        ScheduleListModel(
          id: 'preset_schedule_morning',
          title: 'あさのじゅんび',
          steps: [
            ScheduleStepModel(id: 'mr_1', title: 'おきる', isCompleted: false),
            ScheduleStepModel(id: 'mr_2', title: 'かおを あらう', isCompleted: false),
            ScheduleStepModel(id: 'mr_3', title: 'ごはんを たべる', isCompleted: false),
            ScheduleStepModel(id: 'mr_4', title: 'はを みがく', isCompleted: false),
            ScheduleStepModel(id: 'mr_5', title: 'きがえる', isCompleted: false),
            ScheduleStepModel(id: 'mr_6', title: 'かばんを せよう', isCompleted: false),
          ],
        ),
      ];

      for (var schedule in presets) {
        await _storageService.saveScheduleList(schedule);
      }
      _scheduleLists = presets;
    } else {
      _scheduleLists = lists;
    }

    setState(() {
      _currentScheduleList = _scheduleLists.first;
      _isLoading = false;
    });
  }

  /// スケジュールのステップのチェック状態を切り替えます
  void _toggleStep(ScheduleStepModel step) async {
    if (_currentScheduleList == null) return;

    // 現在のステップ状態を反転
    final updatedSteps = _currentScheduleList!.steps.map((s) {
      if (s.id == step.id) {
        return s.copyWith(isCompleted: !s.isCompleted);
      }
      return s;
    }).toList();

    final updatedList = _currentScheduleList!.copyWith(steps: updatedSteps);

    // ストレージに保存
    await _storageService.saveScheduleList(updatedList);

    // 画面状態の更新
    setState(() {
      _currentScheduleList = updatedList;
      // 全体のリスト内でも更新しておく
      final idx = _scheduleLists.indexWhere((l) => l.id == updatedList.id);
      if (idx >= 0) {
        _scheduleLists[idx] = updatedList;
      }
    });

    // 全てのタスクが完了したかチェック
    if (updatedList.steps.every((s) => s.isCompleted)) {
      _showCongratsDialog();
    }
  }

  /// スケジュール全体を未完了にリセットします
  void _resetSchedule() async {
    if (_currentScheduleList == null) return;

    final resetSteps = _currentScheduleList!.steps.map((s) {
      return s.copyWith(isCompleted: false);
    }).toList();

    final updatedList = _currentScheduleList!.copyWith(steps: resetSteps);

    await _storageService.saveScheduleList(updatedList);

    setState(() {
      _currentScheduleList = updatedList;
      final idx = _scheduleLists.indexWhere((l) => l.id == updatedList.id);
      if (idx >= 0) {
        _scheduleLists[idx] = updatedList;
      }
    });
  }

  /// 全完了時のお祝いダイアログ
  void _showCongratsDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'できた！',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 28, color: Colors.orangeAccent),
            textAlign: TextAlign.center,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '⭐⭐⭐',
                style: TextStyle(fontSize: 48),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              const Text(
                'ぜんぶ できました！\nたいへん よくできました！',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'えらいね！ぱちぱちぱち！',
                style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              ),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('やったー！', style: TextStyle(fontSize: 16)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('スケジュール', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          if (_currentScheduleList != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _resetSchedule,
              tooltip: 'やりなおす',
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // 1. スケジュール切り替え用のセグメント表示
                _buildScheduleSelector(),

                // 2. ステップ一覧表示
                Expanded(
                  child: _currentScheduleList == null || _currentScheduleList!.steps.isEmpty
                      ? const Center(child: Text('スケジュールがありません。'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _currentScheduleList!.steps.length,
                          itemBuilder: (context, index) {
                            final step = _currentScheduleList!.steps[index];
                            return _buildStepCard(step, index + 1);
                          },
                        ),
                ),
              ],
            ),
    );
  }

  /// スケジュール切り替え用セレクタ
  Widget _buildScheduleSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: _scheduleLists.map((list) {
          final isSelected = _currentScheduleList?.id == list.id;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6.0),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _currentScheduleList = list;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? Theme.of(context).primaryColor : Colors.white,
                  borderRadius: BorderRadius.circular(30), // カプセル型
                  border: Border.all(
                    color: isSelected ? Theme.of(context).primaryColor : Colors.grey.shade300,
                    width: 2,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Theme.of(context).primaryColor.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          )
                        ]
                      : [],
                ),
                child: Text(
                  list.title,
                  style: TextStyle(
                    fontFamily: 'Quicksand',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.white : Colors.black87,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// 各ステップカードの構築
  Widget _buildStepCard(ScheduleStepModel step, int stepNumber) {
    final bool isDone = step.isCompleted;

    return _TactileStepCard(
      step: step,
      stepNumber: stepNumber,
      isDone: isDone,
      onTap: () => _toggleStep(step),
    );
  }
}

// =====================================================================
// Soft Tactile (柔らかい触感) 専用のカスタムコンポーネント
// =====================================================================

class _TactileStepCard extends StatefulWidget {
  final ScheduleStepModel step;
  final int stepNumber;
  final bool isDone;
  final VoidCallback onTap;

  const _TactileStepCard({
    required this.step,
    required this.stepNumber,
    required this.isDone,
    required this.onTap,
  });

  @override
  State<_TactileStepCard> createState() => _TactileStepCardState();
}

class _TactileStepCardState extends State<_TactileStepCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final themeColor = Theme.of(context).primaryColor;
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 80),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: widget.isDone ? 0.6 : 1.0,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            decoration: BoxDecoration(
              color: widget.isDone ? Colors.grey.shade50 : Colors.white,
              borderRadius: BorderRadius.circular(24), // ぷっくり角丸
              border: Border.all(
                color: widget.isDone ? Colors.grey.shade300 : themeColor.withOpacity(0.3),
                width: 2.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(widget.isDone ? 0.01 : 0.03),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                // ステップ番号バッジ
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: widget.isDone ? Colors.grey.shade400 : themeColor,
                    shape: BoxShape.circle,
                    boxShadow: widget.isDone
                        ? []
                        : [
                            BoxShadow(
                              color: themeColor.withOpacity(0.3),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            )
                          ],
                  ),
                  child: Center(
                    child: Text(
                      '${widget.stepNumber}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        fontFamily: 'Quicksand',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                
                // タイトル
                Expanded(
                  child: Text(
                    widget.step.title,
                    style: TextStyle(
                      fontFamily: 'Quicksand',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      decoration: widget.isDone ? TextDecoration.lineThrough : null,
                      color: widget.isDone ? Colors.grey.shade500 : const Color(0xFF2C3E50),
                    ),
                  ),
                ),
                
                // チェックボックス（Softデザイン）
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: widget.isDone ? Colors.green.shade100 : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.isDone ? Colors.green : Colors.grey.shade400,
                      width: 2.5,
                    ),
                  ),
                  child: widget.isDone
                      ? const Icon(Icons.check, color: Colors.green, size: 20)
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
