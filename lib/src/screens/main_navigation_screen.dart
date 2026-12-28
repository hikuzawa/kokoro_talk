import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/review_service.dart';
import '../services/storage_service.dart';
import 'comm_board_screen.dart';
import 'parent_gate_screen.dart';
import 'settings_screen.dart';

/// メインナビゲーション画面。
/// 下部にボトムナビゲーションバーを持ち、こころトークと設定の画面を切り替えます。
/// 設定タブは保護者確認（ペアレンタルゲート）を通過した場合のみ開きます。
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  static const int _boardIndex = 0;
  static const int _settingsIndex = 1;

  int _selectedIndex = _boardIndex;

  /// 一度ゲートを通過したら、アプリを閉じるまでは再入力を求めません。
  bool _isParentVerified = false;

  final List<Widget> _screens = const [
    CommBoardScreen(),
    SettingsScreen(),
  ];

  Future<void> _onItemTapped(int index) async {
    var justPassedGate = false;
    if (index == _settingsIndex && !_isParentVerified) {
      final passed = await ParentGateScreen.show(context);
      if (!passed) return;
      _isParentVerified = true;
      justPassedGate = true;
    }

    if (!mounted) return;
    setState(() {
      _selectedIndex = index;
    });

    if (justPassedGate) {
      ReviewService(Provider.of<StorageService>(context, listen: false))
          .maybeRequestReview();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            activeIcon: Icon(Icons.chat_bubble),
            label: 'こころトーク',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.lock_outline),
            activeIcon: Icon(Icons.settings),
            label: 'せってい',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Theme.of(context).primaryColor,
        unselectedItemColor: Colors.grey,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        elevation: 8,
      ),
    );
  }
}
