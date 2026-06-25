import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/card_model.dart';
import '../services/storage_service.dart';

/// プレミアムプラン限定のカード表示・非表示カスタマイズ画面。
/// リストからチェックを外すことで、コミュニケーションボードにカードを表示させないように制御できます。
class CardVisibilityScreen extends StatefulWidget {
  const CardVisibilityScreen({super.key});

  @override
  State<CardVisibilityScreen> createState() => _CardVisibilityScreenState();
}

class _CardVisibilityScreenState extends State<CardVisibilityScreen> {
  late StorageService _storageService;
  List<CardModel> _allCards = [];
  List<String> _hiddenCardIds = [];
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
    setState(() {
      _allCards = _storageService.getAllCards();
      _hiddenCardIds = _storageService.getHiddenCardIds();
      _isLoading = false;
    });
  }

  void _toggleVisibility(String cardId, bool isVisible) async {
    setState(() {
      if (isVisible) {
        _hiddenCardIds.remove(cardId);
      } else {
        if (!_hiddenCardIds.contains(cardId)) {
          _hiddenCardIds.add(cardId);
        }
      }
    });
    await _storageService.saveHiddenCardIds(_hiddenCardIds);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('カードのひょうじ設定', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.amber.shade50,
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.amber),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'チェックを外したカードは、おしゃべりボードに表示されなくなります。お子様の認知に合わせて調整してください。',
                          style: TextStyle(fontSize: 13, color: Colors.black87, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _allCards.length,
                    itemBuilder: (context, index) {
                      final card = _allCards[index];
                      final isVisible = !_hiddenCardIds.contains(card.id);
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: CheckboxListTile(
                          activeColor: Theme.of(context).primaryColor,
                          title: Text(card.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          subtitle: Text('カテゴリ: ${card.category} ${card.isPreset ? "(システム)" : "(カスタム)"}'),
                          value: isVisible,
                          secondary: _buildCardImage(card, size: 40),
                          onChanged: (bool? value) {
                            if (value != null) {
                              _toggleVisibility(card.id, value);
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildCardImage(CardModel card, {required double size}) {
    if (card.imagePath.startsWith('emoji:')) {
      final emoji = card.imagePath.substring(6);
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(emoji, style: TextStyle(fontSize: size * 0.55)),
      );
    } else if (card.imagePath.isEmpty || card.imagePath == 'text:') {
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.text_fields, color: Colors.grey),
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
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(categoryIcon, size: size * 0.6, color: Colors.grey),
      );
    } else {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(
          File(card.imagePath),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (ctx, err, stack) => const Icon(Icons.broken_image, color: Colors.grey),
        ),
      );
    }
  }
}
