import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../models/card_model.dart';
import '../services/storage_service.dart';

/// 絵カードの新規作成画面。
/// 写真撮影（カメラ）またはギャラリーからの画像選択、名前（テキスト）入力、カテゴリ（ドロップダウン）選択、ローカル保存をサポートします。
class CardEditScreen extends StatefulWidget {
  const CardEditScreen({super.key});

  @override
  State<CardEditScreen> createState() => _CardEditScreenState();
}

class _CardEditScreenState extends State<CardEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  String _selectedCategory = 'きもち';
  XFile? _imageFile;
  final ImagePicker _picker = ImagePicker();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  /// 画像を選択する（カメラまたはギャラリー）
  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 600,
        maxHeight: 600,
        imageQuality: 80,
      );
      if (pickedFile != null) {
        setState(() {
          _imageFile = pickedFile;
        });
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('画像の取得に失敗しました。')),
        );
      }
    }
  }

  /// 絵カードを保存する
  void _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_imageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('しゃしんを えらんでください。')),
      );
      return;
    }

    final storageService = Provider.of<StorageService>(context, listen: false);

    // ユニークなID（タイムスタンプを利用）で新規カスタムカードを生成
    final card = CardModel(
      id: 'custom_card_${DateTime.now().millisecondsSinceEpoch}',
      name: _nameController.text.trim(),
      imagePath: _imageFile!.path,
      category: _selectedCategory,
      isPreset: false,
    );

    await storageService.saveCard(card);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('「${card.name}」カードをつくりました！')),
      );
      Navigator.of(context).pop(true); // 成功フラグを呼び出し元に渡す
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('あたらしくカードをつくる', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. 画像選択とプレビュー
              const Text(
                'しゃしん・イラスト',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black54),
              ),
              const SizedBox(height: 8),
              _buildImageSelector(),
              
              const SizedBox(height: 24),
              
              // 2. カード名（読み上げ名）入力
              const Text(
                'カードのなまえ（おしゃべりする ことば）',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black54),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nameController,
                maxLength: 12,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                decoration: InputDecoration(
                  hintText: '例: おちゃ、ねる、うれしい',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'なまえを にゅうりょくしてください。';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // 3. カテゴリ選択用ドロップダウン
              const Text(
                'カテゴリ',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black54),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedCategory,
                    isExpanded: true,
                    icon: const Icon(Icons.arrow_drop_down, size: 30),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                    items: const [
                      DropdownMenuItem(value: 'きもち', child: Text('きもち')),
                      DropdownMenuItem(value: 'たべもの', child: Text('たべもの')),
                      DropdownMenuItem(value: 'あくしょん', child: Text('あくしょん')),
                      DropdownMenuItem(value: 'ばしょ', child: Text('ばしょ')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedCategory = val;
                        });
                      }
                    },
                  ),
                ),
              ),

              const SizedBox(height: 40),

              // 4. 保存ボタン
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: _save,
                  child: const Text('ほぞんする', style: TextStyle(fontSize: 18)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageSelector() {
    return Container(
      width: double.infinity,
      height: 200,
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade300, width: 2, style: BorderStyle.solid),
      ),
      child: _imageFile == null
          ? Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildPickButton(
                  icon: Icons.camera_alt,
                  label: 'カメラでとる',
                  onPressed: () => _pickImage(ImageSource.camera),
                ),
                Container(width: 1.5, height: 100, color: Colors.grey.shade300),
                _buildPickButton(
                  icon: Icons.photo_library,
                  label: 'アルバムから',
                  onPressed: () => _pickImage(ImageSource.gallery),
                ),
              ],
            )
          : Stack(
              children: [
                // 選択画像プレビュー
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Image.file(
                      File(_imageFile!.path),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                // 画像削除（選びなおし）ボタン
                Positioned(
                  right: 12,
                  top: 12,
                  child: CircleAvatar(
                    backgroundColor: Colors.black54,
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () {
                        setState(() {
                          _imageFile = null;
                        });
                      },
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildPickButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 48, color: Colors.grey.shade600),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey.shade700),
            ),
          ],
        ),
      ),
    );
  }
}
