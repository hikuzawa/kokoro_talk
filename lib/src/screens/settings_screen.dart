import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/storage_service.dart';
import '../services/tts_service.dart';
import '../providers/theme_provider.dart';
import 'card_edit_screen.dart';
import 'custom_cards_screen.dart';

/// 設定・管理画面。
/// リストUI形式で、プランのご案内（月額300円）、カード管理、こえ・しんどう等の詳細設定を提供します。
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
      _isLoading = false;
    });
  }

  /// プレミアム案内ダイアログの表示（無料・有料の機能比較表、テスト購入機能付き）
  void _showPremiumBenefitsDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final isPrem = _storageService.isPremium();
            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.star, color: Colors.amber),
                  SizedBox(width: 8),
                  Text('ココロプレミアム', style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('月額 300円 で以下のすべてのプレミアム機能が解放されます。', style: TextStyle(fontSize: 14)),
                    const SizedBox(height: 16),
                    _buildFeatureComparisonRow('カスタムカード作成', '5枚まで', '無制限'),
                    _buildFeatureComparisonRow('こえの高さ・速さ調整', '固定', '自由に変更可能'),
                    _buildFeatureComparisonRow('自動読み上げ ON/OFF', '常にON', '変更可能'),
                    _buildFeatureComparisonRow('しんどう（振動）設定', '常にON', '変更可能'),
                    _buildFeatureComparisonRow('プレミアムテーマ色', 'パステルのみ', 'ピンク/ブルー/グリーン'),
                    _buildFeatureComparisonRow('広告表示', '表示あり', '完全非表示'),
                    const SizedBox(height: 24),
                    Center(
                      child: Text(
                        isPrem ? '◆ 現在プレミアムプランに加入中 ◆' : '◆ 現在は無料プランです ◆',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isPrem ? Colors.green : Colors.grey.shade600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actionsAlignment: MainAxisAlignment.spaceBetween,
              actions: [
                // 開発・テスト用のダミープラン切り替えボタン
                TextButton(
                  onPressed: () async {
                    final nextState = !isPrem;
                    await _storageService.savePremium(nextState);
                    // ダイアログ内の状態更新
                    setDialogState(() {});
                    // 親画面の状態更新
                    setState(() {});
                    // テーマカラーの同期（無料に戻る場合は標準テーマへ）
                    if (!nextState) {
                      if (context.mounted) {
                        Provider.of<ThemeProvider>(context, listen: false).setThemeColor('pastel');
                      }
                    }
                  },
                  child: Text(
                    isPrem ? 'デモ: 無料に戻す' : 'デモ: 購入する (300円)',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                  child: const Text('とじる'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildFeatureComparisonRow(String feature, String freeVal, String premiumVal) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(feature, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87)),
          const SizedBox(height: 2),
          Row(
            children: [
              Expanded(
                child: Text('無料: $freeVal', style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ),
              Expanded(
                child: Text(
                  'プレミアム: $premiumVal',
                  style: const TextStyle(fontSize: 12, color: Colors.indigo, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const Divider(height: 8),
        ],
      ),
    );
  }

  /// 設定のリスト項目の構築用ヘルパー
  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Widget? trailing,
    bool isPremiumOnly = false,
  }) {
    final isPremium = _storageService.isPremium();
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: Icon(icon, color: isPremiumOnly && !isPremium ? Colors.grey : Theme.of(context).primaryColor, size: 28),
        title: Row(
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            if (isPremiumOnly && !isPremium) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.amber.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: const Text(
                  'プレミアム',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.amber),
                ),
              ),
            ]
          ],
        ),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 13)),
        trailing: trailing ?? const Icon(Icons.chevron_right),
        onTap: () {
          if (isPremiumOnly && !isPremium) {
            _showPremiumBenefitsDialog();
          } else {
            onTap();
          }
        },
      ),
    );
  }

  /// 音声設定ダイアログの表示 (プレミアム専用)
  void _showTtsSettingsDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('こえのせってい', style: TextStyle(fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 速度
                  Row(
                    children: [
                      const Icon(Icons.speed, color: Colors.grey),
                      const SizedBox(width: 8),
                      const Text('はやさ', style: TextStyle(fontWeight: FontWeight.bold)),
                      Expanded(
                        child: Slider(
                          value: _speechRate,
                          min: 0.1,
                          max: 1.0,
                          divisions: 9,
                          label: '${(_speechRate * 10).round()}',
                          onChanged: (val) async {
                            setDialogState(() => _speechRate = val);
                            setState(() => _speechRate = val);
                            await _ttsService.updateSpeechRate(val);
                          },
                        ),
                      ),
                    ],
                  ),
                  // ピッチ
                  Row(
                    children: [
                      const Icon(Icons.height, color: Colors.grey),
                      const SizedBox(width: 8),
                      const Text('たかさ', style: TextStyle(fontWeight: FontWeight.bold)),
                      Expanded(
                        child: Slider(
                          value: _speechPitch,
                          min: 0.5,
                          max: 2.0,
                          divisions: 15,
                          label: '${(_speechPitch * 10).round() / 10}',
                          onChanged: (val) async {
                            setDialogState(() => _speechPitch = val);
                            setState(() => _speechPitch = val);
                            await _ttsService.updateSpeechPitch(val);
                          },
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.volume_up),
                    label: const Text('テストでこえをきく'),
                    onPressed: () => _ttsService.speak('こんにちは。こえのたかさとはやさはどうですか？'),
                  ),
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
      },
    );
  }

  /// テーマカラー選択ダイアログの表示 (プレミアム専用)
  void _showThemeColorDialog() {
    showDialog(
      context: context,
      builder: (context) {
        final themeProvider = Provider.of<ThemeProvider>(context);
        return AlertDialog(
          title: const Text('テーマカラーのへんこう', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildColorOptionTile(context, themeProvider, 'pastel', '標準パステル (紫)', const Color(0xFF8A88FF)),
              _buildColorOptionTile(context, themeProvider, 'pastel_pink', 'パステルピンク', const Color(0xFFFFB5B5)),
              _buildColorOptionTile(context, themeProvider, 'pastel_blue', 'パステルブルー', const Color(0xFF9AD0F5)),
              _buildColorOptionTile(context, themeProvider, 'pastel_green', 'パステルグリーン', const Color(0xFF98E298)),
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

  Widget _buildColorOptionTile(
    BuildContext context,
    ThemeProvider provider,
    String key,
    String label,
    Color color,
  ) {
    final isSelected = provider.themeColorName == key;
    return ListTile(
      leading: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.grey.shade300, width: 1.5),
        ),
      ),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      trailing: isSelected ? const Icon(Icons.check, color: Colors.green) : null,
      onTap: () {
        provider.setThemeColor(key);
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('テーマカラーを「$label」にへんこうしました。')),
        );
      },
    );
  }

  /// プリセットカード一覧をダイアログで確認
  void _showPresetCardsDialog() {
    final presets = _storageService.getAllCards().where((c) => c.isPreset).toList();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('プリセットカード一覧', style: TextStyle(fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: double.maxFinite,
            height: 350,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: presets.length,
              itemBuilder: (context, index) {
                final card = presets[index];
                return ListTile(
                  leading: Icon(_getCategoryIcon(card.category), color: Colors.grey),
                  title: Text(card.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('カテゴリ: ${card.category}'),
                  trailing: const Icon(Icons.lock_outline, color: Colors.grey, size: 20),
                );
              },
            ),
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

  @override
  Widget build(BuildContext context) {
    final isPremium = _isLoading ? false : _storageService.isPremium();
    final customCardsCount = _isLoading ? 0 : _storageService.getAllCards().where((c) => !c.isPreset).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('せっていとカードかんり', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                // 1. プレミアム契約セクション
                _buildSectionHeader('プランのご案内'),
                _buildSettingTile(
                  icon: Icons.star_border,
                  title: 'ココロプレミアム (月額 300円)',
                  subtitle: isPremium ? '加入中 (プレミアム機能がすべて有効です)' : '未加入 (タップして詳細を確認)',
                  trailing: isPremium 
                      ? const Icon(Icons.check_circle, color: Colors.green, size: 28)
                      : const Icon(Icons.star, color: Colors.amber, size: 28),
                  onTap: _showPremiumBenefitsDialog,
                ),

                const SizedBox(height: 16),

                // 2. カード管理セクション
                _buildSectionHeader('カードのかんり'),
                _buildSettingTile(
                  icon: Icons.add_photo_alternate_outlined,
                  title: 'あたらしくカードをつくる',
                  subtitle: isPremium ? 'カードを制限なく作成できます' : '自分でつくるカード: $customCardsCount / 5 枚',
                  onTap: () async {
                    if (!isPremium && customCardsCount >= 5) {
                      _showPremiumBenefitsDialog();
                    } else {
                      final result = await Navigator.of(context).push(
                        MaterialPageRoute(builder: (context) => const CardEditScreen()),
                      );
                      if (result == true) {
                        setState(() {});
                      }
                    }
                  },
                ),
                _buildSettingTile(
                  icon: Icons.photo_library_outlined,
                  title: 'つくったカードをかんりする',
                  subtitle: '作成済みのカードの確認・削除を行います',
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(builder: (context) => const CustomCardsScreen()),
                    );
                    setState(() {});
                  },
                ),
                _buildSettingTile(
                  icon: Icons.lock_outline,
                  title: 'プリセットカードをみる',
                  subtitle: '最初から入っている絵カードの一覧を確認します',
                  onTap: _showPresetCardsDialog,
                ),

                const SizedBox(height: 16),

                // 3. アプリの動作設定セクション
                _buildSectionHeader('アプリの動作設定'),
                // こえの設定 (プレミアム)
                _buildSettingTile(
                  icon: Icons.volume_up_outlined,
                  title: 'こえのせってい（はやさ・たかさ）',
                  subtitle: '音声のスピードや音の高さを調整します',
                  onTap: _showTtsSettingsDialog,
                  isPremiumOnly: true,
                ),
                // 自動読み上げトグル (プレミアム)
                _buildSettingTile(
                  icon: Icons.play_circle_outline,
                  title: 'タップで自動おしゃべり',
                  subtitle: 'カードタップ時にその場でおしゃべりします',
                  isPremiumOnly: true,
                  trailing: Switch(
                    value: isPremium ? _storageService.isAutoRead() : true,
                    onChanged: !isPremium ? null : (val) async {
                      await _storageService.saveAutoRead(val);
                      setState(() {});
                    },
                  ),
                  onTap: () {},
                ),
                // バイブレーション設定 (プレミアム)
                _buildSettingTile(
                  icon: Icons.vibration,
                  title: 'しんどうフィードバック',
                  subtitle: 'カードをタップしたときにぷにっと揺らします',
                  isPremiumOnly: true,
                  trailing: Switch(
                    value: isPremium ? _storageService.isVibrationEnabled() : true,
                    onChanged: !isPremium ? null : (val) async {
                      await _storageService.saveVibrationEnabled(val);
                      setState(() {});
                    },
                  ),
                  onTap: () {},
                ),
                // テーマカラー設定 (プレミアム)
                _buildSettingTile(
                  icon: Icons.color_lens_outlined,
                  title: 'テーマカラーのへんこう',
                  subtitle: 'アプリのメインカラーを変更します',
                  onTap: _showThemeColorDialog,
                  isPremiumOnly: true,
                ),
              ],
            ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8, top: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.black54,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
