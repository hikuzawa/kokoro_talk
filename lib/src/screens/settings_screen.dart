import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/card_model.dart';
import '../services/storage_service.dart';
import '../services/tts_service.dart';
import 'card_edit_screen.dart';

/// 設定・カスタムカード管理画面。
/// 音声の速度・ピッチの設定スライダー、登録カード一覧の確認・削除、新規カード作成遷移を提供します。
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late StorageService _storageService;
  late TtsService _ttsService;

  double _speechRate = 0.5;
  double _speechPitch = 1.0;
  List<CardModel> _allCards = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  void _loadData() {
    _storageService = Provider.of<StorageService>(context, listen: false);
    _ttsService = Provider.of<TtsService>(context, listen: false);

    setState(() {
      _speechRate = _storageService.getSpeechRate();
      _speechPitch = _storageService.getSpeechPitch();
      _allCards = _storageService.getAllCards();
      _isLoading = false;
    });
  }

  /// 音声速度スライダー変更時の処理
  void _onRateChanged(double val) async {
    setState(() {
      _speechRate = val;
    });
    await _ttsService.updateSpeechRate(val);
  }

  /// 音声ピッチスライダー変更時の処理
  void _onPitchChanged(double val) async {
    setState(() {
      _speechPitch = val;
    });
    await _ttsService.updateSpeechPitch(val);
  }

  /// 音声設定のテスト再生
  void _testSpeech() async {
    await _ttsService.speak('こんにちは。声の高さと速さはどうですか？');
  }

  /// 絵カードの削除処理
  void _deleteCard(CardModel card) async {
    if (card.isPreset) return; // 念のため

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('カードのさくじょ', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Text('「${card.name}」を けしても いいですか？'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('キャンセル'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('けす', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await _storageService.deleteCard(card.id);
      setState(() {
        _allCards = _storageService.getAllCards();
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('「${card.name}」を けしました。')),
        );
      }
    }
  }

  /// 新規カード作成画面への遷移
  void _navigateToCardEdit() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const CardEditScreen()),
    );
    // 保存されて戻ってきた場合はデータを再ロード
    if (result == true) {
      setState(() {
        _allCards = _storageService.getAllCards();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // 画面が表示されるたびにカード一覧を最新状態にロード
    if (!_isLoading) {
      _allCards = _storageService.getAllCards();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('せっていとカードかんり', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. セクション：音声読み上げの設定
                  _buildSectionTitle('こえのせってい'),
                  _buildTtsSettingsCard(),
                  
                  const SizedBox(height: 24),
                  
                  // 2. セクション：カードの新規追加ボタン
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      icon: const Icon(Icons.add_photo_alternate_outlined, size: 24),
                      label: const Text('あたらしくカードをつくる', style: TextStyle(fontSize: 18)),
                      onPressed: _navigateToCardEdit,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 3. セクション：カード一覧管理
                  _buildSectionTitle('カードのかんり（つくったカードのみ けせます）'),
                  _buildCardList(),
                ],
              ),
            ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black54),
      ),
    );
  }

  Widget _buildTtsSettingsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // 速度スライダー
            Row(
              children: [
                const Icon(Icons.speed, color: Colors.grey),
                const SizedBox(width: 12),
                const Expanded(
                  flex: 2,
                  child: Text('はやさ', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
                Expanded(
                  flex: 5,
                  child: Slider(
                    value: _speechRate,
                    min: 0.1,
                    max: 1.0,
                    divisions: 9,
                    label: '${(_speechRate * 10).round()}',
                    onChanged: _onRateChanged,
                  ),
                ),
              ],
            ),
            
            // ピッチスライダー
            Row(
              children: [
                const Icon(Icons.height, color: Colors.grey),
                const SizedBox(width: 12),
                const Expanded(
                  flex: 2,
                  child: Text('たかさ', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
                Expanded(
                  flex: 5,
                  child: Slider(
                    value: _speechPitch,
                    min: 0.5,
                    max: 2.0,
                    divisions: 15,
                    label: '${(_speechPitch * 10).round() / 10}',
                    onChanged: _onPitchChanged,
                  ),
                ),
              ],
            ),
            
            const Divider(height: 24),
            
            // テスト再生ボタン
            OutlinedButton.icon(
              icon: const Icon(Icons.volume_up),
              label: const Text('テストでこえをきく'),
              onPressed: _testSpeech,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardList() {
    final customCards = _allCards.where((c) => !c.isPreset).toList();
    final presetCards = _allCards.where((c) => c.isPreset).toList();

    return Column(
      children: [
        // ユーザーが作成したカード
        if (customCards.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: const Center(
              child: Text(
                '自分でつくったカードは まだありません。',
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: customCards.length,
            itemBuilder: (context, index) {
              final card = customCards[index];
              return _buildCardItemTile(card, canDelete: true);
            },
          ),
        
        const SizedBox(height: 20),
        _buildSectionTitle('プリセットカード（システムが用意したカード）'),
        
        // プリセットカードリスト
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: presetCards.length,
          itemBuilder: (context, index) {
            final card = presetCards[index];
            return _buildCardItemTile(card, canDelete: false);
          },
        ),
      ],
    );
  }

  Widget _buildCardItemTile(CardModel card, {required bool canDelete}) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      elevation: 1,
      child: ListTile(
        leading: card.imagePath.startsWith('assets/')
            ? Icon(_getCategoryIcon(card.category), color: Colors.grey)
            : ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image.file(
                  File(card.imagePath),
                  width: 40,
                  height: 40,
                  fit: BoxFit.cover,
                  errorBuilder: (ctx, err, stack) => const Icon(Icons.broken_image, color: Colors.grey),
                ),
              ),
        title: Text(card.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Text('カテゴリ: ${card.category}'),
        trailing: canDelete
            ? IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                onPressed: () => _deleteCard(card),
              )
            : const Icon(Icons.lock_outline, color: Colors.grey, size: 20),
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'きもち':
        return Icons.emoji_emotions_outlined;
      case 'たべもの':
        return Icons.restaurant;
      case 'あくしょん':
        return Icons.directions_run;
      case 'ばしょ':
        return Icons.place_outlined;
      default:
        return Icons.image;
    }
  }
}
