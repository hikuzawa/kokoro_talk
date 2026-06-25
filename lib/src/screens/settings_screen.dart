import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../services/storage_service.dart';
import '../services/tts_service.dart';
import '../providers/theme_provider.dart';
import '../ad/ad_manager.dart';
import 'card_edit_screen.dart';
import 'custom_cards_screen.dart';
import 'card_visibility_screen.dart';
import 'insights_screen.dart';

/// 設定・管理画面。
/// リストUI形式で、プランのご案内（月額300円）、カード管理、分析レポート、詳細な動作設定を提供します。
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

  // バナー広告用変数
  BannerAd? _bannerAd;
  bool _isBannerAdLoaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
      _loadAdIfNeeded();
    });
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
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

  /// 広告ロード処理
  void _loadAdIfNeeded() {
    _bannerAd?.dispose();
    _bannerAd = null;
    _isBannerAdLoaded = false;

    final isPremium = _storageService.isPremium();
    final isTest = Platform.environment.containsKey('FLUTTER_TEST');
    if (isPremium || isTest) {
      setState(() {});
      return;
    }

    _bannerAd = AdManager().createBannerAd(
      onAdLoaded: (ad) {
        setState(() {
          _isBannerAdLoaded = true;
        });
      },
      onAdFailedToLoad: (ad, error) {
        debugPrint('Settings BannerAd failed to load: $error');
      },
    );
    _bannerAd?.load();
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
                    _buildFeatureComparisonRow('こえのキャラクター選択', '標準ボイス固定', 'おにいさん/おねえさんのこえ等'),
                    _buildFeatureComparisonRow('こころ分析レポート', '利用不可', 'よく使う言葉や傾向の可視化'),
                    _buildFeatureComparisonRow('カードの表示・非表示', '利用不可', '認知にあわせた非表示設定'),
                    _buildFeatureComparisonRow('しんどう（振動）設定', '常にON', '変更可能'),
                    _buildFeatureComparisonRow('自動おしゃべり設定', '常にON', '変更可能（溜めて再生可）'),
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
                    if (!context.mounted) return;
                    // ダイアログ内の状態更新
                    setDialogState(() {});
                    // 親画面の状態更新
                    setState(() {});
                    // 広告の再ロード / 破棄
                    _loadAdIfNeeded();
                    // テーマカラーの同期（無料に戻る場合は標準テーマへ）
                    if (!nextState) {
                      Provider.of<ThemeProvider>(context, listen: false).setThemeColor('pastel');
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

  /// 音声設定ダイアログの表示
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

  /// 日本語話者ボイス選択ダイアログ (プレミアム専用)
  void _showTtsVoiceDialog() async {
    final voices = await _ttsService.getAvailableJapaneseVoices();
    final selectedVoice = _storageService.getSelectedTtsVoice();

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('こえのキャラクター選択', style: TextStyle(fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: double.maxFinite,
            height: 250,
            child: ListView(
              shrinkWrap: true,
              children: [
                // 標準ボイス
                RadioListTile<String?>(
                  title: const Text('標準音声（デフォルト）', style: TextStyle(fontWeight: FontWeight.bold)),
                  value: null,
                  groupValue: selectedVoice,
                  activeColor: Theme.of(context).primaryColor,
                  onChanged: (val) async {
                    await _ttsService.updateVoice(null);
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                    setState(() {});
                  },
                ),
                // 検出されたボイス
                ...voices.where((v) => v != '標準音声（システムデフォルト）').map((voice) {
                  String displayName = voice;
                  // Google音声等のIDを少しシンプルにして表示
                  if (voice.contains('ja-jp-x')) {
                    final suffix = voice.split('-').last;
                    displayName = 'キャラクター $suffix';
                  } else if (voice.length > 20) {
                    displayName = '${voice.substring(0, 18)}...';
                  }
                  return RadioListTile<String?>(
                    title: Text(displayName, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('ID: $voice', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                    value: voice,
                    groupValue: selectedVoice,
                    activeColor: Theme.of(context).primaryColor,
                    onChanged: (val) async {
                      await _ttsService.updateVoice(val);
                      if (!context.mounted) return;
                      Navigator.of(context).pop();
                      setState(() {});
                    },
                  );
                }),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('キャンセル'),
            ),
          ],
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
          : Column(
              children: [
                Expanded(
                  child: ListView(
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
                        icon: Icons.visibility_off_outlined,
                        title: 'カードのひょうじ・ひひょうじ',
                        subtitle: '使わないカードを隠して認知の混乱を防ぎます',
                        isPremiumOnly: true,
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(builder: (context) => const CardVisibilityScreen()),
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

                      // 3. データと分析セクション
                      _buildSectionHeader('データと分析'),
                      _buildSettingTile(
                        icon: Icons.bar_chart_outlined,
                        title: 'こころ分析レポート',
                        subtitle: 'よくつかう言葉や感情カテゴリの比率を分析します',
                        isPremiumOnly: true,
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(builder: (context) => const InsightsScreen()),
                          );
                        },
                      ),

                      const SizedBox(height: 16),

                      // 4. アプリの動作設定セクション
                      _buildSectionHeader('アプリの動作設定'),
                      _buildSettingTile(
                        icon: Icons.volume_up_outlined,
                        title: 'こえのせってい（はやさ・たかさ）',
                        subtitle: '音声のスピードや音の高さを調整します',
                        onTap: _showTtsSettingsDialog,
                      ),
                      _buildSettingTile(
                        icon: Icons.record_voice_over_outlined,
                        title: 'こえのキャラクター選択',
                        subtitle: 'おねえさんのこえ、おにいさんのこえ等を選択します',
                        isPremiumOnly: true,
                        onTap: _showTtsVoiceDialog,
                      ),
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
                      _buildSettingTile(
                        icon: Icons.color_lens_outlined,
                        title: 'テーマカラーのへんこう',
                        subtitle: 'アプリのメインカラーを変更します',
                        isPremiumOnly: true,
                        onTap: _showThemeColorDialog,
                      ),
                    ],
                  ),
                ),
                // 下部：バナー広告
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
