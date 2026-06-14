import 'dart:math';
import 'package:flutter/material.dart';

/// 保護者向け機能（設定など）へのアクセスを制限するゲート画面。
/// 簡単な計算問題（足し算）を出題し、正解した場合のみ次の画面に進めます。
class ParentGateScreen extends StatefulWidget {
  final Widget destinationScreen;

  const ParentGateScreen({super.key, required this.destinationScreen});

  @override
  State<ParentGateScreen> createState() => _ParentGateScreenState();
}

class _ParentGateScreenState extends State<ParentGateScreen> {
  late int _num1;
  late int _num2;
  late int _correctAnswer;
  String _inputAnswer = '';
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _generateProblem();
  }

  /// ランダムな足し算問題を生成します（一桁〜簡単な二桁）
  void _generateProblem() {
    final random = Random();
    _num1 = random.nextInt(9) + 3; // 3〜11
    _num2 = random.nextInt(9) + 2; // 2〜10
    _correctAnswer = _num1 + _num2;
    _inputAnswer = '';
    _errorMessage = '';
  }

  void _onKeyPress(String val) {
    setState(() {
      _errorMessage = '';
      if (val == 'C') {
        _inputAnswer = '';
      } else if (val == '⌫') {
        if (_inputAnswer.isNotEmpty) {
          _inputAnswer = _inputAnswer.substring(0, _inputAnswer.length - 1);
        }
      } else {
        if (_inputAnswer.length < 3) {
          _inputAnswer += val;
        }
      }
    });
  }

  void _submit() {
    final userAns = int.tryParse(_inputAnswer);
    if (userAns == _correctAnswer) {
      // 正解の場合は目的の画面へ遷移（スタックを入れ替えて戻った時にゲートに戻らないようにする）
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => widget.destinationScreen),
      );
    } else {
      setState(() {
        _errorMessage = 'ざんねん！ちがいます。もういちど ちょうせんしてね。';
        _inputAnswer = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ほごしゃゲート', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: Column(
              children: [
                const SizedBox(height: 16),
                const Text(
                  'おとなのひとが かくにんしてください',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.redAccent),
                ),
                const SizedBox(height: 8),
                const Text(
                  'つぎの けいさんをといて、すうじをにゅうりょくしてください。',
                  style: TextStyle(fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                
                // 計算式の表示
                Text(
                  '$_num1  +  $_num2  =  ${_inputAnswer.isEmpty ? "?" : _inputAnswer}',
                  style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
                ),
                
                if (_errorMessage.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    _errorMessage,
                    style: const TextStyle(color: Colors.red, fontSize: 14, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                ],
                
                const SizedBox(height: 24),
                
                // 数字キーパッド UI
                _buildKeypad(),
                
                const SizedBox(height: 24),
                
                // 決定ボタン
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: _inputAnswer.isEmpty ? null : _submit,
                    child: const Text('OK (すすむ)', style: TextStyle(fontSize: 18)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypad() {
    final List<List<String>> keys = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['C', '0', '⌫'],
    ];

    return Column(
      children: keys.map((row) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: row.map((key) {
            return Padding(
              padding: const EdgeInsets.all(6.0),
              child: SizedBox(
                width: 70,
                height: 70,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: key == 'C' || key == '⌫' 
                        ? Colors.grey.shade300 
                        : Colors.white,
                    foregroundColor: Colors.black87,
                    elevation: 1,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => _onKeyPress(key),
                  child: Text(
                    key,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      }).toList(),
    );
  }
}
