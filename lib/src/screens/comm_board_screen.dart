import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:vibration/vibration.dart';
import '../models/card_model.dart';
import '../services/storage_service.dart';
import '../services/tts_service.dart';
import '../theme/aura_theme.dart';

/// コミュニケーションボード画面。
/// 上部にセンテンスバー、中央にカテゴリタブ、下部にタップしやすい大判絵カードグリッドを配置します。
class CommBoardScreen extends StatefulWidget {
  const CommBoardScreen({super.key});

  @override
  State<CommBoardScreen> createState() => _CommBoardScreenState();
}

class _CommBoardScreenState extends State<CommBoardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<CardModel> _sentenceCards = [];
  final List<String> _categories = ['きもち', 'たべもの', 'あくしょん', 'ばしょ'];

  late StorageService _storageService;
  late TtsService _ttsService;
  List<CardModel> _allCards = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _categories.length, vsync: this);
    _tabController.addListener(() {
      setState(() {}); // タブ切り替え時に背景色などを再描画するため
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _loadData() {
    _storageService = Provider.of<StorageService>(context, listen: false);
    _ttsService = Provider.of<TtsService>(context, listen: false);
    setState(() {
      _allCards = _storageService.getAllCards();
      _isLoading = false;
    });
  }

  /// 画面が再表示（設定変更や新規カード追加後に戻ってきた場合）された際のデータリロード用
  void _reloadData() {
    setState(() {
      _allCards = _storageService.getAllCards();
    });
  }

  /// カテゴリ別のパステル背景色を取得
  Color _getCategoryColor(String category) {
    switch (category) {
      case 'きもち':
        return AuraTheme.categoryFeelingColor;
      case 'たべもの':
        return AuraTheme.categoryFoodColor;
      case 'あくしょん':
        return AuraTheme.categoryActionColor;
      case 'ばしょ':
        return AuraTheme.categoryPlaceColor;
      default:
        return Colors.grey.shade200;
    }
  }

  /// カード選択時の処理
  void _onCardTap(CardModel card) async {
    setState(() {
      _sentenceCards.add(card);
    });

    // 即座に日本語で音声読み上げ
    await _ttsService.speak(card.name);

    // ハプティクスフィードバック（振動）
    try {
      final hasVib = await Vibration.hasVibrator();
      if (hasVib) {
        await Vibration.vibrate(duration: 50);
      }
    } catch (e) {
      debugPrint('Vibration failed: $e');
    }
  }

  /// センテンス全体の音声再生
  void _speakSentence() async {
    if (_sentenceCards.isEmpty) return;
    final text = _sentenceCards.map((c) => c.name).join(' ');
    await _ttsService.speak(text);
  }

  /// センテンスから最後のカードを1つ削除
  void _removeLastCard() {
    if (_sentenceCards.isNotEmpty) {
      setState(() {
        _sentenceCards.removeLast();
      });
    }
  }

  /// センテンスをクリア
  void _clearSentence() {
    setState(() {
      _sentenceCards.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    // 設定変更から戻った際などにリストを更新できるよう、ウィジェットツリー監視のためリロード
    if (!_isLoading) {
      _allCards = _storageService.getAllCards();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('こころトーク', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _reloadData,
            tooltip: 'カードデータを更新',
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // 1. 上部：センテンスバー
                _buildSentenceBar(),
                
                // 2. 中央：カテゴリタブ
                _buildCategoryTabBar(),

                // 3. 下部：カードグリッド
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: _categories.map((category) {
                      return _buildCardGrid(category);
                    }).toList(),
                  ),
                ),
              ],
            ),
    );
  }

  /// センテンスバーの構築
  Widget _buildSentenceBar() {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Row(
        children: [
          // カード横スクロール領域
          Expanded(
            child: SizedBox(
              height: 70,
              child: _sentenceCards.isEmpty
                  ? Center(
                      child: Text(
                        'カードをタップしてね',
                        style: TextStyle(color: Colors.grey.shade400, fontSize: 16),
                      ),
                    )
                  : ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _sentenceCards.length,
                      itemBuilder: (context, index) {
                        final card = _sentenceCards[index];
                        final catColor = _getCategoryColor(card.category);
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: catColor.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: catColor, width: 1.5),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // プレビュー画像（画像がない場合やプリセットの場合は適宜代替）
                              _buildCardImage(card, size: 40),
                              const SizedBox(width: 6),
                              Text(
                                card.name,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ),
          
          // 操作ボタンエリア（縦線で区切る）
          Container(
            height: 50,
            width: 1.5,
            color: Colors.grey.shade300,
            margin: const EdgeInsets.symmetric(horizontal: 8),
          ),

          // 再生ボタン
          IconButton(
            icon: const Icon(Icons.volume_up, color: Colors.blueAccent, size: 32),
            onPressed: _sentenceCards.isEmpty ? null : _speakSentence,
            tooltip: 'おしゃべりする',
          ),
          
          // 1つ削除ボタン
          IconButton(
            icon: const Icon(Icons.backspace, color: Colors.orangeAccent, size: 28),
            onPressed: _sentenceCards.isEmpty ? null : _removeLastCard,
            tooltip: '1つもどす',
          ),

          // クリアボタン
          IconButton(
            icon: const Icon(Icons.delete_forever, color: Colors.redAccent, size: 28),
            onPressed: _sentenceCards.isEmpty ? null : _clearSentence,
            tooltip: 'ぜんぶけす',
          ),
        ],
      ),
    );
  }

  /// カテゴリ選択用タブバーの構築
  Widget _buildCategoryTabBar() {
    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: TabBar(
        controller: _tabController,
        isScrollable: false,
        indicatorColor: _getCategoryColor(_categories[_tabController.index]),
        indicatorWeight: 4,
        labelColor: Colors.black87,
        unselectedLabelColor: Colors.grey,
        labelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        tabs: _categories.map((category) {
          final color = _getCategoryColor(category);
          return Tab(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _tabController.index == _categories.indexOf(category)
                    ? color.withOpacity(0.3)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(category),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// カード選択グリッドの構築
  Widget _buildCardGrid(String category) {
    final cards = _allCards.where((c) => c.category == category).toList();

    if (cards.isEmpty) {
      return const Center(
        child: Text('まだカードがありません。「せってい」からカードをつくれますよ。'),
      );
    }

    final catColor = _getCategoryColor(category);

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, // タップしやすい大きなサイズにするため2列に
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1.1,
      ),
      itemCount: cards.length,
      itemBuilder: (context, index) {
        final card = cards[index];
        return InkWell(
          onTap: () => _onCardTap(card),
          borderRadius: BorderRadius.circular(16),
          child: Card(
            elevation: 2,
            color: catColor.withOpacity(0.15),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: catColor, width: 2),
            ),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // カード画像
                  Expanded(
                    child: _buildCardImage(card, size: 80),
                  ),
                  const SizedBox(height: 8),
                  // カード名
                  Text(
                    card.name,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// カード画像のヘルパーメソッド
  Widget _buildCardImage(CardModel card, {required double size}) {
    if (card.imagePath.startsWith('assets/')) {
      // プリセット等のアセットファイル（現状アセットはダミー画像になるため、プレースホルダーを返す）
      // アセットフォルダが無いことによるクラッシュを防ぐため、Image.assetの代わりにアイコンを表示
      IconData categoryIcon = Icons.image;
      switch (card.category) {
        case 'きもち':
          categoryIcon = Icons.emoji_emotions_outlined;
          break;
        case 'たべもの':
          categoryIcon = Icons.restaurant;
          break;
        case 'あくしょん':
          categoryIcon = Icons.directions_run;
          break;
        case 'ばしょ':
          categoryIcon = Icons.place_outlined;
          break;
      }
      return Icon(categoryIcon, size: size * 0.7, color: _getCategoryColor(card.category));
    } else {
      // ユーザーが撮影したローカルファイル
      // ファイルの読み込み失敗でクラッシュしないようエラーハンドラを指定
      try {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.file(
            File(card.imagePath),
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Icon(Icons.broken_image, size: size * 0.6, color: Colors.red.shade300);
            },
          ),
        );
      } catch (e) {
        return Icon(Icons.broken_image, size: size * 0.6, color: Colors.red.shade300);
      }
    }
  }
}
