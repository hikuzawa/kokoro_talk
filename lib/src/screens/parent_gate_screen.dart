import 'dart:math';
import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../theme/aura_theme.dart';

/// 保護者確認（ペアレンタルゲート）画面。
///
/// 設定・課金・外部リンクなど、子どもが誤って操作すると困る領域の手前に置きます。
/// 数字を漢数字で提示することで、未就学児が偶然突破しにくいようにしています。
///
/// 認証に成功すると `Navigator.pop(context, true)` を返します。
class ParentGateScreen extends StatefulWidget {
  const ParentGateScreen({super.key});

  /// ゲートを表示し、突破できた場合に true を返します。
  static Future<bool> show(BuildContext context) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const ParentGateScreen(),
        fullscreenDialog: true,
      ),
    );
    return result ?? false;
  }

  @override
  State<ParentGateScreen> createState() => _ParentGateScreenState();
}

class _ParentGateScreenState extends State<ParentGateScreen> {
  static const List<String> _kanjiDigits = [
    'ゼロ', 'いち', 'に', 'さん', 'よん', 'ご', 'ろく', 'なな', 'はち', 'きゅう',
  ];
  static const List<String> _kanji = [
    '〇', '一', '二', '三', '四', '五', '六', '七', '八', '九',
  ];

  final Random _random = Random();
  late int _left;
  late int _right;
  String _input = '';
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _newQuestion();
  }

  void _newQuestion() {
    if (AppConfig.screenshotMode) {
      // 撮影用ビルドでは自動操作で突破できるよう出題を固定する（答えは7）
      _left = 3;
      _right = 4;
    } else {
      // 合計が2桁になる組み合わせにして、当てずっぽうでの突破を難しくします。
      _left = 3 + _random.nextInt(7); // 3〜9
      _right = 3 + _random.nextInt(7); // 3〜9
    }
    _input = '';
    _hasError = false;
  }

  void _onDigitPressed(String digit) {
    if (_input.length >= 2) return;
    setState(() {
      _input += digit;
      _hasError = false;
    });
  }

  void _onBackspace() {
    if (_input.isEmpty) return;
    setState(() {
      _input = _input.substring(0, _input.length - 1);
      _hasError = false;
    });
  }

  void _onSubmit() {
    if (_input.isEmpty) return;
    if (int.tryParse(_input) == _left + _right) {
      Navigator.of(context).pop(true);
      return;
    }
    // 誤答時は問題を差し替えて、総当たりでの突破を防ぎます。
    setState(() {
      _newQuestion();
      _hasError = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('保護者の方へ', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_person_outlined, size: 44, color: AuraTheme.pastelAccent),
                  const SizedBox(height: 10),
                  const Text(
                    'この先は保護者向けの設定画面です。\n下の計算の答えを入力してください。',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, color: AuraTheme.pastelTextSecondary, height: 1.5),
                  ),
                  const SizedBox(height: 18),

                  // 出題エリア
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: AuraTheme.pastelSurface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.grey.shade300, width: 2),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${_kanji[_left]} ＋ ${_kanji[_right]} ＝ ？',
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            color: AuraTheme.pastelTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '（${_kanjiDigits[_left]} たす ${_kanjiDigits[_right]}）',
                          style: const TextStyle(fontSize: 13, color: AuraTheme.pastelTextSecondary),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // 入力表示
                  Container(
                    width: double.infinity,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F2F6),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _hasError ? Colors.redAccent : Colors.grey.shade300,
                        width: 2,
                      ),
                    ),
                    child: Text(
                      _input.isEmpty ? '‥' : _input,
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 6,
                        color: AuraTheme.pastelTextPrimary,
                      ),
                    ),
                  ),

                  SizedBox(
                    height: 24,
                    child: _hasError
                        ? const Padding(
                            padding: EdgeInsets.only(top: 6),
                            child: Text(
                              'こたえが ちがいます。もういちど お試しください。',
                              style: TextStyle(color: Colors.redAccent, fontSize: 13),
                            ),
                          )
                        : null,
                  ),

                  // テンキー
                  _buildKeypad(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypad() {
    final rows = <List<String>>[
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['back', '0', 'ok'],
    ];

    return Column(
      children: rows.map((row) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: row.map((key) {
              switch (key) {
                case 'back':
                  return _buildKey(
                    keyId: 'back',
                    child: const Icon(Icons.backspace_outlined, size: 24),
                    onPressed: _input.isEmpty ? null : _onBackspace,
                    color: const Color(0xFFFFEAA7),
                    semanticsLabel: '1文字消す',
                  );
                case 'ok':
                  return _buildKey(
                    keyId: 'ok',
                    child: const Icon(Icons.check, size: 28),
                    onPressed: _input.isEmpty ? null : _onSubmit,
                    color: const Color(0xFFD2F1D2),
                    semanticsLabel: '決定',
                  );
                default:
                  return _buildKey(
                    keyId: key,
                    child: Text(
                      key,
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    onPressed: () => _onDigitPressed(key),
                    color: AuraTheme.pastelSurface,
                    semanticsLabel: key,
                  );
              }
            }).toList(),
          ),
        );
      }).toList(),
    );
  }

  /// テンキーの1キー。[keyId] はテストから個々のキーを特定するために使います。
  Widget _buildKey({
    required String keyId,
    required Widget child,
    required VoidCallback? onPressed,
    required Color color,
    required String semanticsLabel,
  }) {
    final isEnabled = onPressed != null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Semantics(
        label: semanticsLabel,
        button: true,
        child: SizedBox(
          key: ValueKey('parent_gate_key_$keyId'),
          width: 78,
          height: 52,
          child: Material(
            color: isEnabled ? color : Colors.grey.shade200,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onPressed,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.grey.shade300, width: 1.5),
                ),
                child: DefaultTextStyle.merge(
                  style: TextStyle(
                    color: isEnabled ? AuraTheme.pastelTextPrimary : Colors.grey.shade400,
                  ),
                  child: IconTheme.merge(
                    data: IconThemeData(
                      color: isEnabled ? AuraTheme.pastelTextPrimary : Colors.grey.shade400,
                    ),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
