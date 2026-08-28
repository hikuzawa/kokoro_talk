import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../config/app_config.dart';
import '../services/storage_service.dart';
import '../services/tts_service.dart';
import '../providers/theme_provider.dart';
import '../theme/aura_theme.dart';
import '../ad/ad_manager.dart';
import 'card_edit_screen.dart';
import 'custom_cards_screen.dart';
import 'card_visibility_screen.dart';
import 'insights_screen.dart';
import 'legal_screen.dart';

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
        if (!mounted) return;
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
    // 画面表示時にオンライン上の最新契約状態を取得
    _storageService.updatePremiumStatusFromNetwork().then((_) {
      if (mounted) setState(() {});
    });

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
                    const Text(
                      '${AppConfig.premiumPriceLabel}（税込）で以下のすべてのプレミアム機能が解放されます。',
                      style: TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    _buildFeatureComparisonRow('カスタムカード作成', '5枚まで', '無制限'),
                    _buildFeatureComparisonRow('こころ分析レポート', '利用不可', 'よく使う言葉や傾向の可視化'),
                    _buildFeatureComparisonRow('カードの表示・非表示', '利用不可', '認知にあわせた非表示設定'),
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

                    // ストア審査で必須となるサブスクリプションの明示（期間・自動更新・解約方法・規約）
                    const SizedBox(height: 20),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    const Text(
                      '・プラン名: ${AppConfig.premiumProductName}\n'
                      '・料金: ${AppConfig.premiumPriceLabel}（税込）\n'
                      '・期間: ${AppConfig.premiumPeriodLabel}\n'
                      '・期間終了の24時間以上前に自動更新をオフにしない限り、同額で自動更新されます。\n'
                      '・解約は端末の「サブスクリプション」設定からいつでも行えます。',
                      style: TextStyle(fontSize: 11, color: Colors.black54, height: 1.6),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 4,
                      children: [
                        TextButton(
                          style: _compactLinkStyle,
                          onPressed: () => LegalScreen.open(context, LegalDocument.subscriptionTerms),
                          child: const Text('サブスクの詳細', style: TextStyle(fontSize: 11)),
                        ),
                        TextButton(
                          style: _compactLinkStyle,
                          onPressed: () => LegalScreen.open(context, LegalDocument.termsOfUse),
                          child: const Text('利用規約', style: TextStyle(fontSize: 11)),
                        ),
                        TextButton(
                          style: _compactLinkStyle,
                          onPressed: () => LegalScreen.open(context, LegalDocument.privacyPolicy),
                          child: const Text('プライバシーポリシー', style: TextStyle(fontSize: 11)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actionsAlignment: MainAxisAlignment.spaceBetween,
              actions: [
                // 左側：購入情報の復元 (リストアボタンはApple審査の必須要件)
                TextButton(
                  onPressed: () async {
                    try {
                      final purchaserInfo = await Purchases.restorePurchases();
                      final isEntitled = purchaserInfo.entitlements.all[AppConfig.premiumEntitlementId]?.isActive ?? false;
                      await _storageService.savePremium(isEntitled);
                      
                      if (!context.mounted) return;
                      setDialogState(() {});
                      setState(() {});
                      _loadAdIfNeeded();

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(isEntitled ? '購入情報を復元しました！' : '有効な購入情報が見つかりませんでした。')),
                      );
                    } catch (e) {
                      debugPrint('Restore failed: $e');
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('復元に失敗しました: $e')),
                      );
                    }
                  },
                  child: const Text('復元する', style: TextStyle(fontSize: 13)),
                ),
                
                // 右側：購入または閉じる
                Row(
                  children: [
                    if (!isPrem) ...[
                      ElevatedButton(
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          try {
                            // Offeringsからパッケージを取得して購入を呼び出し
                            final offerings = await Purchases.getOfferings();
                            if (offerings.current != null && offerings.current!.availablePackages.isNotEmpty) {
                              final package = offerings.current!.availablePackages.first;
                              final purchaseResult = await Purchases.purchasePackage(package);
                              final isEntitled = purchaseResult.customerInfo.entitlements.all[AppConfig.premiumEntitlementId]?.isActive ?? false;
                              await _storageService.savePremium(isEntitled);
                              
                              if (!context.mounted) return;
                              setDialogState(() {});
                              setState(() {});
                              _loadAdIfNeeded();

                              messenger.showSnackBar(
                                const SnackBar(content: Text('購入が完了しました！')),
                              );
                            } else {
                              messenger.showSnackBar(
                                const SnackBar(content: Text('購入可能なプランが見つかりませんでした。')),
                              );
                            }
                          } catch (e) {
                            debugPrint('Purchase failed: $e');
                            messenger.showSnackBar(
                              SnackBar(content: Text('購入手続きでエラーが発生しました: $e')),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amber,
                          foregroundColor: Colors.black87,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                        child: const Text('購入する (${AppConfig.premiumPriceLabel})', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 8),
                    ],
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      child: const Text('とじる'),
                    ),
                  ],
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
    
    // 無料プランかつプレミアム専用機能の場合は、鍵アイコンをデフォルトにする
    final Widget defaultTrailing = (isPremiumOnly && !isPremium)
        ? const Icon(Icons.lock_outline, color: Colors.grey)
        : const Icon(Icons.chevron_right);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: Icon(icon, color: isPremiumOnly && !isPremium ? Colors.grey : Theme.of(context).primaryColor, size: 28),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 13)),
        trailing: trailing ?? defaultTrailing,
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
  void _showTtsVoiceDialog() {
    final selectedVoice = _storageService.getSelectedTtsVoice();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('こえのキャラクター選択', style: TextStyle(fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: double.maxFinite,
            height: 300,
            child: ListView(
              shrinkWrap: true,
              children: [
                _buildVoiceRadioTile('標準音声（システムデフォルト）', null, selectedVoice),
                _buildVoiceRadioTile('おねえさんのこえ (高い女性の声)', 'oneesan', selectedVoice),
                _buildVoiceRadioTile('おにいさんのこえ (少し低い男性の声)', 'oniisan', selectedVoice),
                _buildVoiceRadioTile('アニメ声 (かわいい高い声)', 'anime', selectedVoice),
                _buildVoiceRadioTile('落ち着いたお兄さん (低い男性の声)', 'ojisan', selectedVoice),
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

  Widget _buildVoiceRadioTile(String label, String? value, String? groupValue) {
    return RadioListTile<String?>(
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
      value: value,
      groupValue: groupValue,
      activeColor: Theme.of(context).primaryColor,
      onChanged: (val) async {
        final navigator = Navigator.of(context);
        await _ttsService.updateVoice(val);
        navigator.pop();
        setState(() {});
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
              _buildColorOptionTile(context, themeProvider, 'pastel', '標準パステル (紫)', AuraTheme.themeColors['pastel']!),
              _buildColorOptionTile(context, themeProvider, 'pastel_pink', 'パステルピンク', AuraTheme.themeColors['pastel_pink']!),
              _buildColorOptionTile(context, themeProvider, 'pastel_blue', 'パステルブルー', AuraTheme.themeColors['pastel_blue']!),
              _buildColorOptionTile(context, themeProvider, 'pastel_green', 'パステルグリーン', AuraTheme.themeColors['pastel_green']!),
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
                  leading: Text(
                    card.imagePath.startsWith('emoji:') ? card.imagePath.substring(6) : '🔤',
                    style: const TextStyle(fontSize: 26),
                  ),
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

  /// お問い合わせ先メールアドレスをクリップボードへコピーします。
  Future<void> _copySupportEmail() async {
    await Clipboard.setData(const ClipboardData(text: AppConfig.supportEmail));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('メールアドレスをコピーしました。')),
    );
  }

  static final ButtonStyle _compactLinkStyle = TextButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
    minimumSize: Size.zero,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );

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
                        onTap: _showTtsVoiceDialog,
                      ),
                      _buildSettingTile(
                        icon: Icons.play_circle_outline,
                        title: 'タップで自動おしゃべり',
                        subtitle: 'カードタップ時にその場でおしゃべりします',
                        trailing: Switch(
                          value: _storageService.isAutoRead(),
                          onChanged: (val) async {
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
                        trailing: Switch(
                          value: _storageService.isVibrationEnabled(),
                          onChanged: (val) async {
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
                        onTap: _showThemeColorDialog,
                      ),

                      const SizedBox(height: 16),

                      // 5. このアプリについて
                      _buildSectionHeader('このアプリについて'),
                      _buildSettingTile(
                        icon: Icons.privacy_tip_outlined,
                        title: 'プライバシーポリシー',
                        subtitle: '取得する情報と、その取り扱いについて',
                        onTap: () => LegalScreen.open(context, LegalDocument.privacyPolicy),
                      ),
                      _buildSettingTile(
                        icon: Icons.description_outlined,
                        title: '利用規約',
                        subtitle: '本アプリのご利用にあたっての条件',
                        onTap: () => LegalScreen.open(context, LegalDocument.termsOfUse),
                      ),
                      _buildSettingTile(
                        icon: Icons.autorenew,
                        title: 'サブスクリプションについて',
                        subtitle: '料金・自動更新・解約方法のご案内',
                        onTap: () => LegalScreen.open(context, LegalDocument.subscriptionTerms),
                      ),
                      _buildSettingTile(
                        icon: Icons.mail_outline,
                        title: 'お問い合わせ',
                        subtitle: AppConfig.supportEmail,
                        trailing: const Icon(Icons.copy_outlined),
                        onTap: _copySupportEmail,
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: Text(
                          '${AppConfig.appName}  バージョン ${AppConfig.appVersion}',
                          style: const TextStyle(fontSize: 12, color: Colors.black38),
                        ),
                      ),
                      const SizedBox(height: 16),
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
