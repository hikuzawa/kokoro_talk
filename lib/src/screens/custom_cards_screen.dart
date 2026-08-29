import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/card_model.dart';
import '../services/storage_service.dart';
import '../theme/aura_theme.dart';

/// 作成済みのカスタムカードのみを一覧表示・削除できる管理画面。
class CustomCardsScreen extends StatefulWidget {
  const CustomCardsScreen({super.key});

  @override
  State<CustomCardsScreen> createState() => _CustomCardsScreenState();
}

class _CustomCardsScreenState extends State<CustomCardsScreen> {
  late StorageService _storageService;
  List<CardModel> _customCards = [];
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
    _reloadCards();
  }

  void _reloadCards() {
    final allCards = _storageService.getAllCards();
    setState(() {
      _customCards = allCards.where((c) => !c.isPreset).toList();
      _isLoading = false;
    });
  }

  /// 絵カードの削除確認と実行
  void _deleteCard(CardModel card) async {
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
      _reloadCards();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('「${card.name}」を けしました。')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('つくったカードのかんり', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _customCards.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.photo_library_outlined, size: 64, color: Colors.grey.shade400),
                      const SizedBox(height: 16),
                      Text(
                        'つくったカードは まだありません。',
                        style: TextStyle(color: Colors.grey.shade500, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _customCards.length,
                  itemBuilder: (context, index) {
                    final card = _customCards[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      elevation: 1,
                      child: ListTile(
                        leading: _buildLeadingWidget(card),
                        title: Text(
                          card.name,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AuraTheme.pastelTextPrimary),
                        ),
                        subtitle: Text('カテゴリ: ${card.category}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 28),
                          onPressed: () => _deleteCard(card),
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  /// 各カードの先頭に表示するアイコン・画像ウィジェット
  Widget _buildLeadingWidget(CardModel card) {
    if (card.imagePath.startsWith('emoji:')) {
      final emoji = card.imagePath.substring(6);
      return Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(emoji, style: const TextStyle(fontSize: 24)),
      );
    } else if (card.imagePath.isEmpty || card.imagePath == 'text:') {
      return Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.text_fields, color: Colors.grey),
      );
    } else {
      final resolvedPath = _storageService.resolveImagePath(card.imagePath);
      if (resolvedPath == null) {
        return const Icon(Icons.broken_image, color: Colors.grey);
      }
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(
          File(resolvedPath),
          width: 48,
          height: 48,
          fit: BoxFit.cover,
          errorBuilder: (ctx, err, stack) => const Icon(Icons.broken_image, color: Colors.grey),
        ),
      );
    }
  }
}
