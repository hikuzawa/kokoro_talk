import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../models/card_model.dart';
import '../services/storage_service.dart';
import '../theme/aura_theme.dart';

enum CardSourceType { photo, emoji, textOnly }

/// 絵カードの新規作成画面。
/// 写真撮影・画像選択、絵文字入力、テキストのみ（画像なし）の3つの画像タイプからカードを作成できます。
class CardEditScreen extends StatefulWidget {
  const CardEditScreen({super.key});

  @override
  State<CardEditScreen> createState() => _CardEditScreenState();
}

class _CardEditScreenState extends State<CardEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emojiController = TextEditingController();
  String _selectedCategory = 'きもち';
  XFile? _imageFile;
  final ImagePicker _picker = ImagePicker();
  CardSourceType _sourceType = CardSourceType.photo;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(() {
      if (_sourceType == CardSourceType.textOnly) {
        setState(() {}); // 「なまえのみ」プレビュー更新のため
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emojiController.dispose();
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

    String pathValue = '';

    if (_sourceType == CardSourceType.photo && _imageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('しゃしんを えらんでください。')),
      );
      return;
    }

    if (_sourceType == CardSourceType.emoji) {
      final emoji = _emojiController.text.trim();
      if (emoji.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('えもじを にゅうりょくしてください。')),
        );
        return;
      }
      pathValue = 'emoji:$emoji';
    } else if (_sourceType == CardSourceType.textOnly) {
      pathValue = 'text:'; // 画像なし（名前のみ）
    }

    final storageService = Provider.of<StorageService>(context, listen: false);

    // 無料プラン作成上限チェック (プレミアムプラン未加入かつ作成済カスタムカード数が5枚以上の場合)
    final isPremium = storageService.isPremium();
    final customCardsCount = storageService.getAllCards().where((c) => !c.isPreset).length;
    if (!isPremium && customCardsCount >= 5) {
      _showPremiumLimitDialog();
      return;
    }

    // 写真は image_picker のキャッシュ領域に置かれ、OSにいつ削除されてもおかしくない。
    // アプリ専用ディレクトリへコピーし、端末のパス変更にも耐える相対参照で保存する。
    if (_sourceType == CardSourceType.photo) {
      setState(() => _isSaving = true);
      try {
        pathValue = await storageService.persistCardImage(_imageFile!.path);
      } catch (e) {
        debugPrint('Failed to persist card image: $e');
        if (!mounted) return;
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('しゃしんの ほぞんに しっぱいしました。')),
        );
        return;
      }
    }

    // ユニークなIDで新規カスタムカードを生成
    final card = CardModel(
      id: 'custom_card_${DateTime.now().millisecondsSinceEpoch}',
      name: _nameController.text.trim(),
      imagePath: pathValue,
      category: _selectedCategory,
      isPreset: false,
    );

    await storageService.saveCard(card);

    if (mounted) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('「${card.name}」カードをつくりました！')),
      );
      Navigator.of(context).pop(true); // 成功フラグを呼び出し元に渡す
    }
  }

  void _showPremiumLimitDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('プレミアムのご案内', style: TextStyle(fontWeight: FontWeight.bold)),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('自分でつくるカードは、無料プランでは【5枚まで】となっています。'),
              SizedBox(height: 12),
              Text('「ココロプレミアム (月額300円)」に加入すると、カードを無制限につくることができます！'),
              SizedBox(height: 8),
              Text('※ 設定画面からプレミアムプランのご案内・切り替えが可能です。', style: TextStyle(fontSize: 13, color: Colors.grey)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('とじる'),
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
              // 1. タイプ選択セグメント
              const Text(
                'カードのタイプ',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black54),
              ),
              const SizedBox(height: 10),
              _buildTypeSelector(),
              
              const SizedBox(height: 24),

              // 2. ビジュアルプレビュー・入力エリア
              _buildVisualInputArea(),
              
              const SizedBox(height: 24),
              
              // 3. カード名（読み上げ名）入力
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

              // 4. カテゴリ選択用ドロップダウン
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
                      DropdownMenuItem(value: 'きほん', child: Text('きほん')),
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

              // 5. 保存ボタン
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onPressed: _isSaving ? null : _save,
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                        )
                      : const Text('ほぞんする', style: TextStyle(fontSize: 18)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// タイプ選択セグメントの構築
  Widget _buildTypeSelector() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return ToggleButtons(
          direction: Axis.horizontal,
          onPressed: (int index) {
            setState(() {
              _sourceType = CardSourceType.values[index];
            });
          },
          borderRadius: const BorderRadius.all(Radius.circular(16)),
          selectedBorderColor: Theme.of(context).primaryColor,
          selectedColor: Colors.white,
          fillColor: Theme.of(context).primaryColor,
          color: Colors.black54,
          constraints: BoxConstraints.expand(
            width: (constraints.maxWidth - 4) / 3, // 3分割
            height: 48,
          ),
          isSelected: [
            _sourceType == CardSourceType.photo,
            _sourceType == CardSourceType.emoji,
            _sourceType == CardSourceType.textOnly,
          ],
          children: const <Widget>[
            Text('しゃしん', style: TextStyle(fontWeight: FontWeight.bold)),
            Text('えもじ', style: TextStyle(fontWeight: FontWeight.bold)),
            Text('なまえのみ', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        );
      },
    );
  }

  /// 選択されたタイプに応じたプレビュー・入力エリアの構築
  Widget _buildVisualInputArea() {
    switch (_sourceType) {
      case CardSourceType.photo:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'しゃしん・イラスト',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black54),
            ),
            const SizedBox(height: 8),
            _buildImageSelector(),
          ],
        );
      case CardSourceType.emoji:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'えもじを入力',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black54),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _emojiController,
                    maxLength: 2,
                    style: const TextStyle(fontSize: 24),
                    decoration: InputDecoration(
                      hintText: '😊, 🍎, 🏠 など',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    onChanged: (_) => setState(() {}), // プレビュー反映のため
                  ),
                ),
                const SizedBox(width: 16),
                // プレビュー表示
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade300, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _emojiController.text.trim().isEmpty ? '❓' : _emojiController.text.trim(),
                    style: const TextStyle(fontSize: 40),
                  ),
                ),
              ],
            ),
          ],
        );
      case CardSourceType.textOnly:
        // なまえ（画像なし）プレビュー
        final text = _nameController.text.trim().isEmpty ? '（なまえ）' : _nameController.text.trim();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'カードプレビュー (なまえのみ)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black54),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.grey.shade300, width: 2),
              ),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  text,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: AuraTheme.pastelTextPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        );
    }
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
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Image.file(
                      File(_imageFile!.path),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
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
