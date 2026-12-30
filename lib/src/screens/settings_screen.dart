import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../services/purchase_service.dart';
import '../services/review_service.dart';
import '../services/storage_service.dart';
import '../services/tts_service.dart';
import '../providers/theme_provider.dart';
import '../theme/aura_theme.dart';
import 'card_edit_screen.dart';
import 'custom_cards_screen.dart';
import 'card_visibility_screen.dart';
import 'insights_screen.dart';
import 'legal_screen.dart';

/// 設定・管理画面。
/// リストUI形式で、プレミアム（買い切り）のご案内、カード管理、分析レポート、詳細な動作設定を提供します。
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

  /// プレミアム（買い切り）のご案内ダイアログ。
  void _showPremiumBenefitsDialog() {
    final controller = context.read<PremiumController>();

    // 表示のたびにストアから最新の商品情報を取り直す（価格表記をストアに合わせるため）
    if (!controller.isPremium) {
      controller.loadProduct();
    }

    showDialog(
      context: context,
      builder: (dialogContext) {
        return Consumer<PremiumController>(
          builder: (context, premium, _) {
            final isPrem = premium.isPremium;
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
                    Text(
                      '${premium.priceLabel} の買い切りで、以下のすべての機能が使えるようになります。'
                      '月額料金はかからず、一度のお支払いでずっとお使いいただけます。\n\n'
                      'なお、無料のままでも広告は表示されません。'
                      'お子様の誤タップを防ぐため、このアプリには広告を一切入れていません。',
                      style: const TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    _buildFeatureComparisonRow('カスタムカード作成', '5枚まで', '無制限'),
                    _buildFeatureComparisonRow('こころ分析レポート', '利用不可', 'よく使う言葉や傾向の可視化'),
                    _buildFeatureComparisonRow('カードの表示・非表示', '利用不可', '認知にあわせた非表示設定'),
                    const SizedBox(height: 24),
                    Center(
                      child: Text(
                        isPrem ? '◆ 購入済み（すべての機能が使えます） ◆' : '◆ 現在は無料プランです ◆',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isPrem ? Colors.green : Colors.grey.shade600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    if (!isPrem && premium.product != null && !premium.isJapaneseYen) ...[
                      const SizedBox(height: 12),
                      Text(
                        '※ ストアから ${premium.currencyCode} で価格が返っています。\n'
                        'このアプリの表示言語は日本語で固定されているため、'
                        '画面が日本語でも購入通貨とは無関係です。'
                        '通貨はサインイン中の Apple ID の国・地域で決まります。\n'
                        '「設定 > ご自身の名前 > メディアと購入 > アカウントを表示」から'
                        '国または地域をご確認ください。',
                        style: const TextStyle(fontSize: 11, color: Colors.orange, height: 1.5),
                      ),
                    ],
                    if (premium.errorMessage != null && !isPrem) ...[
                      const SizedBox(height: 12),
                      Text(
                        '${premium.errorMessage!}\n通信状況をご確認のうえ、もう一度お試しください。',
                        style: const TextStyle(fontSize: 12, color: Colors.redAccent, height: 1.5),
                      ),
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          style: _compactLinkStyle,
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text('もういちど読み込む', style: TextStyle(fontSize: 12)),
                          onPressed: premium.isBusy ? null : () => premium.loadProduct(),
                        ),
                      ),
                    ],
                    if (!isPrem) ...[
                      const SizedBox(height: 20),
                      const Divider(height: 1),
                      const SizedBox(height: 12),
                      Text(
                        '・商品名: ${AppConfig.premiumProductName}\n'
                        '・料金: ${premium.priceLabel}（税込・1回限りのお支払い）\n'
                        '・自動更新はありません。継続課金は発生しません。\n'
                        '・機種変更や再インストールの際は「復元する」で元に戻せます。',
                        style: const TextStyle(fontSize: 11, color: Colors.black54, height: 1.6),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 4,
                        children: [
                          TextButton(
                            style: _compactLinkStyle,
                            onPressed: () => LegalScreen.open(context, LegalDocument.purchaseTerms),
                            child: const Text('購入について', style: TextStyle(fontSize: 11)),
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
                  ],
                ),
              ),
              actionsAlignment: MainAxisAlignment.spaceBetween,
              actions: [
                // 左側：購入情報の復元（Apple審査の必須要件）
                TextButton(
                  onPressed: premium.isBusy
                      ? null
                      : () async {
                          final messenger = ScaffoldMessenger.of(context);
                          await premium.restore();
                          if (!mounted) return;
                          _refreshAfterPurchase();
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                premium.consumeUnlockedFlag()
                                    ? '購入情報を復元しました！'
                                    : '有効な購入情報が見つかりませんでした。',
                              ),
                            ),
                          );
                        },
                  child: const Text('復元する', style: TextStyle(fontSize: 13)),
                ),

                // 右側：購入または閉じる
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!isPrem) ...[
                      ElevatedButton(
                        onPressed: premium.isBusy || premium.product == null
                            ? null
                            : () async {
                                final messenger = ScaffoldMessenger.of(context);
                                await premium.buy();
                                if (!mounted) return;
                                _refreshAfterPurchase();
                                if (premium.consumeUnlockedFlag()) {
                                  messenger.showSnackBar(
                                    const SnackBar(content: Text('購入が完了しました！')),
                                  );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amber,
                          foregroundColor: Colors.black87,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                        child: premium.isBusy
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(
                                '購入する (${premium.priceLabel})',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    OutlinedButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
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

  /// 購入・復元のあとに、機能ロックの表示を更新します。
  void _refreshAfterPurchase() {
    setState(() {});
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

  /// 日本語話者ボイス選択ダイアログ（タップで即試聴＆保存）
  void _showTtsVoiceDialog() {
    String? selectedVoice = _storageService.getSelectedTtsVoice();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            Widget tile(String title, String subtitle, String? value) {
              return RadioListTile<String?>(
                title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
                value: value,
                groupValue: selectedVoice,
                activeColor: Theme.of(context).primaryColor,
                onChanged: (val) async {
                  setDialogState(() => selectedVoice = val);
                  await _ttsService.updateVoice(val);
                  await _ttsService.previewVoice(val);
                  if (mounted) setState(() {});
                },
              );
            }

            return AlertDialog(
              title: const Text('こえのキャラクター選択', style: TextStyle(fontWeight: FontWeight.bold)),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'タップすると声のサンプルが流れます。プリセット絵カードは自然なリアル音声で再生されます。',
                        style: TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                      const SizedBox(height: 8),
                      tile('おねえさんのこえ（おすすめ）', '明るくやさしい女性の声', 'oneesan'),
                      tile('おにいさんのこえ', 'さわやかな男性の声', 'oniisan'),
                      tile('かわいいこえ', '明るく高めの親しみやすい声', 'anime'),
                      tile('おちついたこえ', 'あたたかい低めの男性の声', 'ojisan'),
                      tile('端末の標準TTS', 'OSに組み込まれた読み上げ音声を使用', TtsService.systemVoiceId),
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: Text(
                          '音声合成：VOICEVOX Nemo',
                          style: TextStyle(fontSize: 11, color: Colors.black45),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    _ttsService.stop();
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('けってい'),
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

  /// サポートページをブラウザで開きます。
  ///
  /// 開けなかった場合に備えて、URLをクリップボードへコピーする導線も用意します。
  Future<void> _openSupportPage() async {
    final messenger = ScaffoldMessenger.of(context);
    final uri = Uri.parse(AppConfig.supportUrl);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (opened) return;
    } catch (e) {
      debugPrint('Failed to open support page: $e');
    }

    await Clipboard.setData(const ClipboardData(text: AppConfig.supportUrl));
    if (!mounted) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('ページを開けなかったため、URLをコピーしました。')),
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
                      _buildSectionHeader('ココロプレミアム'),
                      _buildSettingTile(
                        icon: Icons.star_border,
                        title: 'ココロプレミアム (買い切り)',
                        subtitle: isPremium ? '購入済み (すべての機能が使えます)' : '未購入 (タップして詳細を確認)',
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
                        icon: Icons.shopping_bag_outlined,
                        title: 'ココロプレミアムの購入について',
                        subtitle: '料金・購入の復元・返金のご案内',
                        onTap: () => LegalScreen.open(context, LegalDocument.purchaseTerms),
                      ),
                      _buildSettingTile(
                        icon: Icons.star_rate_outlined,
                        title: 'アプリをレビューで応援する',
                        subtitle: 'App Store でご感想をお寄せください',
                        trailing: const Icon(Icons.open_in_new),
                        onTap: () => ReviewService(_storageService).openStoreReview(),
                      ),
                      _buildSettingTile(
                        icon: Icons.help_outline,
                        title: 'お問い合わせ・よくある質問',
                        subtitle: 'サポートページを開きます',
                        trailing: const Icon(Icons.open_in_new),
                        onTap: _openSupportPage,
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
                ),              ],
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
