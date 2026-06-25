import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:vibration/vibration.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../models/card_model.dart';
import '../services/storage_service.dart';
import '../services/tts_service.dart';
import '../theme/aura_theme.dart';
import '../ad/ad_manager.dart';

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

  // バナー広告用変数
  BannerAd? _bannerAd;
  bool _isBannerAdLoaded = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _categories.length, vsync: this);
    _tabController.addListener(() {
      setState(() {}); // タブ切り替え時に背景色などを再描画するため
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
      _loadAdIfNeeded();
    });
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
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

  /// 広告ロード処理 (無料ユーザーかつ実機環境のみ)
  void _loadAdIfNeeded() {
    final isPremium = _storageService.isPremium();
    final isTest = Platform.environment.containsKey('FLUTTER_TEST');
    if (isPremium || isTest) return;

    _bannerAd = AdManager().createBannerAd(
      onAdLoaded: (ad) {
        setState(() {
          _isBannerAdLoaded = true;
        });
      },
      onAdFailedToLoad: (ad, error) {
        debugPrint('BannerAd failed to load: $error');
      },
    );
    _bannerAd?.load();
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

    // タップ統計数の記録
    await _storageService.incrementCardTapCount(card.id);

    final isPremium = _storageService.isPremium();
    final isAutoRead = _storageService.isAutoRead();
    final isVibrationEnabled = _storageService.isVibrationEnabled();

    // 音声読み上げ設定の連動（無料プランは常に即時再生、プレミアムプランは設定に従う）
    if (!isPremium || isAutoRead) {
      // 即座に日本語で音声読み上げ
      await _ttsService.speak(card.name);
    }

    // ハプティクスフィードバック（振動）設定の連動（無料プランは常にON、プレミアムプランは設定に従う）
    if (!isPremium || isVibrationEnabled) {
      try {
        final hasVib = await Vibration.hasVibrator();
        if (hasVib) {
          await Vibration.vibrate(duration: 50);
        }
      } catch (e) {
        debugPrint('Vibration failed: $e');
      }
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

                // 4. 最下部：バナー広告
                _buildAdWidget(),
              ],
            ),
    );
  }

  /// バナー広告ウィジェットの構築
  Widget _buildAdWidget() {
    final isPremium = _storageService.isPremium();
    final isTest = Platform.environment.containsKey('FLUTTER_TEST');

    // プレミアムプランは完全非表示
    if (isPremium) return const SizedBox.shrink();

    // テスト環境の場合はダミーのバナー枠を表示 (クラッシュ回避)
    if (isTest) {
      return Container(
        height: 50,
        width: double.infinity,
        color: Colors.amber.shade100,
        alignment: Alignment.center,
        child: const Text('広告バナー (プレミアムで非表示化)', style: TextStyle(color: Colors.black54, fontSize: 12, fontWeight: FontWeight.bold)),
      );
    }

    if (_isBannerAdLoaded && _bannerAd != null) {
      return Container(
        alignment: Alignment.center,
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      );
    }

    return const SizedBox.shrink();
  }

  /// センテンスバーの構築
  Widget _buildSentenceBar() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F2F6), // トレイのような少し暗めの凹んだ背景色
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade300, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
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
                        style: TextStyle(color: Colors.grey.shade400, fontSize: 16, fontFamily: 'Quicksand', fontWeight: FontWeight.bold),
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
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: catColor, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.03),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              )
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildCardImage(card, size: 40),
                              const SizedBox(width: 8),
                              Text(
                                card.name,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AuraTheme.pastelTextPrimary),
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
            margin: const EdgeInsets.symmetric(horizontal: 12),
          ),

          // 再生ボタン
          _Toy3dButton(
            icon: Icons.volume_up,
            baseColor: const Color(0xFFD2F1D2),
            shadowColor: const Color(0xFF81C784),
            size: 52,
            tooltip: 'おしゃべりする',
            onPressed: _sentenceCards.isEmpty ? null : _speakSentence,
          ),
          const SizedBox(width: 8),
          
          // 1つ削除ボタン
          _Toy3dButton(
            icon: Icons.backspace,
            baseColor: const Color(0xFFFFEAA7),
            shadowColor: const Color(0xFFFBC02D),
            size: 52,
            tooltip: '1つもどす',
            onPressed: _sentenceCards.isEmpty ? null : _removeLastCard,
          ),
          const SizedBox(width: 8),

          // クリアボタン
          _Toy3dButton(
            icon: Icons.delete_forever,
            baseColor: const Color(0xFFFFD1D1),
            shadowColor: const Color(0xFFE57373),
            size: 52,
            tooltip: 'ぜんぶけす',
            onPressed: _sentenceCards.isEmpty ? null : _clearSentence,
          ),
        ],
      ),
    );
  }

  /// カテゴリ選択用タブバーの構築
  Widget _buildCategoryTabBar() {
    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TabBar(
        controller: _tabController,
        isScrollable: false,
        dividerColor: Colors.transparent,
        labelColor: Colors.black87,
        unselectedLabelColor: Colors.grey,
        labelPadding: const EdgeInsets.symmetric(horizontal: 2), // パディングを削減して横幅に収まりやすくする
        labelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, fontFamily: 'Quicksand'),
        tabs: _categories.map((category) {
          final color = _getCategoryColor(category);
          final isSelected = _tabController.index == _categories.indexOf(category);
          return Tab(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6), // パディングを小さくする
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? color.withOpacity(0.3) : Colors.white.withOpacity(0.5),
                borderRadius: BorderRadius.circular(30), // カプセル型
                border: Border.all(
                  color: isSelected ? color : Colors.grey.shade300,
                  width: 2,
                ),
              ),
              child: Text(category, maxLines: 1, overflow: TextOverflow.ellipsis), // はみ出しを防止
            ),
          );
        }).toList(),
      ),
    );
  }

  /// カード選択グリッドの構築
  Widget _buildCardGrid(String category) {
    // 非表示設定されているカードを除外する
    final hiddenCardIds = _storageService.getHiddenCardIds();
    final cards = _allCards
        .where((c) => c.category == category && !hiddenCardIds.contains(c.id))
        .toList();

    if (cards.isEmpty) {
      return const Center(
        child: Text('表示できるカードがありません。', style: TextStyle(fontFamily: 'Quicksand')),
      );
    }

    final catColor = _getCategoryColor(category);

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, // タップしやすい大きなサイズにするため2列に
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1.05,
      ),
      itemCount: cards.length,
      itemBuilder: (context, index) {
        final card = cards[index];
        return _TactileCard(
          card: card,
          categoryColor: catColor,
          imageWidget: _buildCardImage(card, size: 80),
          onTap: () => _onCardTap(card),
        );
      },
    );
  }

  /// カード画像のヘルパーメソッド
  Widget _buildCardImage(CardModel card, {required double size}) {
    if (card.imagePath.startsWith('emoji:')) {
      final emoji = card.imagePath.substring(6);
      return Center(
        child: Text(
          emoji,
          style: TextStyle(fontSize: size * 0.55),
        ),
      );
    } else if (card.imagePath.isEmpty || card.imagePath == 'text:') {
      return Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            card.name,
            style: TextStyle(
              fontFamily: 'Quicksand',
              fontSize: size * 0.35,
              fontWeight: FontWeight.bold,
              color: AuraTheme.pastelTextPrimary,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    } else if (card.imagePath.startsWith('assets/')) {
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
      try {
        return ClipRRect(
          borderRadius: BorderRadius.circular(16),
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

// =====================================================================
// Soft Tactile (柔らかい触感) 専用のカスタムコンポーネント
// =====================================================================

class _Toy3dButton extends StatefulWidget {
  final IconData icon;
  final Color baseColor;
  final Color shadowColor;
  final double size;
  final VoidCallback? onPressed;
  final String tooltip;

  const _Toy3dButton({
    required this.icon,
    required this.baseColor,
    required this.shadowColor,
    required this.size,
    this.onPressed,
    required this.tooltip,
  });

  @override
  State<_Toy3dButton> createState() => _Toy3dButtonState();
}

class _Toy3dButtonState extends State<_Toy3dButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = widget.onPressed != null;
    final color = isEnabled ? widget.baseColor : Colors.grey.shade200;
    final sColor = isEnabled ? widget.shadowColor : Colors.grey.shade300;

    return GestureDetector(
      onTapDown: isEnabled ? (_) => setState(() => _isPressed = true) : null,
      onTapUp: isEnabled ? (_) {
        setState(() => _isPressed = false);
        widget.onPressed?.call();
      } : null,
      onTapCancel: isEnabled ? () => setState(() => _isPressed = false) : null,
      child: Tooltip(
        message: widget.tooltip,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 60),
          width: widget.size,
          height: widget.size,
          transform: _isPressed 
              ? Matrix4.translationValues(0, 4, 0)
              : Matrix4.identity(),
          decoration: AuraTheme.get3dButtonDecoration(
            baseColor: color,
            shadowColor: sColor,
            isPressed: _isPressed,
          ),
          child: Icon(
            widget.icon,
            color: isEnabled ? AuraTheme.pastelTextPrimary : Colors.grey.shade400,
            size: widget.size * 0.55,
          ),
        ),
      ),
    );
  }
}

class _TactileCard extends StatefulWidget {
  final CardModel card;
  final Color categoryColor;
  final VoidCallback onTap;
  final Widget imageWidget;

  const _TactileCard({
    required this.card,
    required this.categoryColor,
    required this.onTap,
    required this.imageWidget,
  });

  @override
  State<_TactileCard> createState() => _TactileCardState();
}

class _TactileCardState extends State<_TactileCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 80),
        child: Container(
          decoration: AuraTheme.softTactileCardDecoration(widget.categoryColor),
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: widget.imageWidget,
              ),
              const SizedBox(height: 10),
              Text(
                widget.card.name,
                style: const TextStyle(
                  fontFamily: 'Quicksand',
                  fontSize: 18, 
                  fontWeight: FontWeight.bold, 
                  color: AuraTheme.pastelTextPrimary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
