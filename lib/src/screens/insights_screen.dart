import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/card_model.dart';
import '../services/storage_service.dart';
import '../theme/aura_theme.dart';

/// プレミアムプラン限定のこころ分析レポート（使用統計）画面。
/// お子様がどの言葉（カード）を多く発話したかを集計し、ランキングやカテゴリ比率を可視化します。
class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  late StorageService _storageService;
  Map<String, int> _tapCounts = {};
  List<CardModel> _allCards = [];
  bool _isLoading = true;

  /// 集計対象のカテゴリ（表示順）
  static const List<String> _categories = ['きほん', 'きもち', 'たべもの', 'あくしょん', 'ばしょ'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  void _loadData() {
    _storageService = Provider.of<StorageService>(context, listen: false);
    setState(() {
      _tapCounts = _storageService.getCardTapCounts();
      _allCards = _storageService.getAllCards();
      _isLoading = false;
    });
  }

  /// 統計履歴をクリアする処理
  void _clearHistory() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('履歴のクリア', style: TextStyle(fontWeight: FontWeight.bold)),
          content: const Text('これまでの おしゃべり統計データを ぜんぶクリアしますか？'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('キャンセル'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('クリアする', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await _storageService.clearCardTapCounts();
      setState(() {
        _tapCounts = {};
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('統計データをクリアしました。')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // 削除済みカードの統計は集計から除外する
    final cardsById = {for (final c in _allCards) c.id: c};
    final liveTaps = _tapCounts.entries.where((e) => cardsById.containsKey(e.key)).toList();

    // 総タップ数の集計
    final totalTaps = liveTaps.fold(0, (sum, e) => sum + e.value);

    // カテゴリごとのタップ数の集計
    final categoryTaps = <String, int>{
      for (final category in _categories) category: 0,
    };

    for (final entry in liveTaps) {
      final category = cardsById[entry.key]!.category;
      if (categoryTaps.containsKey(category)) {
        categoryTaps[category] = categoryTaps[category]! + entry.value;
      }
    }

    // よく使うカードランキング (Top 5)
    final sortedTaps = liveTaps.toList()..sort((a, b) => b.value.compareTo(a.value));
    final topTaps = sortedTaps.take(5).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('こころ分析レポート', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          if (totalTaps > 0)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined, size: 28),
              onPressed: _clearHistory,
              tooltip: '履歴をクリア',
            )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : totalTaps == 0
              ? _buildEmptyState()
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // 総タップ数カード
                    _buildTotalTapsCard(totalTaps),
                    const SizedBox(height: 20),
                    
                    // カテゴリ使用傾向
                    _buildCategoryChart(categoryTaps, totalTaps),
                    const SizedBox(height: 20),

                    // よく使う言葉ランキング
                    _buildRankingList(topTaps),
                  ],
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bar_chart, size: 80, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            const Text(
              'まだおしゃべりデータがありません',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AuraTheme.pastelTextPrimary),
            ),
            const SizedBox(height: 12),
            const Text(
              'おしゃべりボードでカードをタップすると、ここにタップした言葉の統計レポートが表示されるようになります！',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalTapsCard(int totalTaps) {
    return Card(
      elevation: 0,
      color: Theme.of(context).primaryColor.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: Theme.of(context).primaryColor, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const Text(
              'これまでにおしゃべりした回数',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AuraTheme.pastelTextPrimary),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '$totalTaps',
                  style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor),
                ),
                const SizedBox(width: 4),
                const Text(
                  '回',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AuraTheme.pastelTextPrimary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryChart(Map<String, int> categoryTaps, int totalTaps) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'よくつかうカテゴリ',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AuraTheme.pastelTextPrimary),
            ),
            const SizedBox(height: 16),
            
            // 割合バーグラフ
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 24,
                child: Row(
                  children: categoryTaps.entries.map((entry) {
                    final percentage = totalTaps > 0 ? entry.value / totalTaps : 0.0;
                    if (percentage == 0) return const SizedBox.shrink();
                    return Expanded(
                      flex: (percentage * 100).round(),
                      child: Container(
                        color: AuraTheme.categoryColor(entry.key),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            
            const SizedBox(height: 16),

            // ラベル凡例
            ...categoryTaps.entries.map((entry) {
              final percentage = totalTaps > 0 ? (entry.value / totalTaps * 100).toStringAsFixed(1) : '0';
              final color = AuraTheme.categoryColor(entry.key);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const Spacer(),
                    Text('$percentage%', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black54)),
                    const SizedBox(width: 8),
                    Text('(${entry.value}回)', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildRankingList(List<MapEntry<String, int>> topTaps) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'よく使うことばランキング (Top 5)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AuraTheme.pastelTextPrimary),
            ),
            const SizedBox(height: 16),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: topTaps.length,
              itemBuilder: (context, index) {
                final entry = topTaps[index];
                final card = _allCards.firstWhere((c) => c.id == entry.key);
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: AuraTheme.categoryColor(card.category),
                    child: Text('${index + 1}', style: const TextStyle(color: AuraTheme.pastelTextPrimary, fontWeight: FontWeight.bold)),
                  ),
                  title: Text(
                    card.name,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AuraTheme.pastelTextPrimary),
                  ),
                  subtitle: Text('カテゴリ: ${card.category}'),
                  trailing: Text(
                    '${entry.value} 回',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AuraTheme.pastelTextPrimary),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
