import 'package:flutter/material.dart';
import 'comm_board_screen.dart';
import 'schedule_screen.dart';
import 'parent_gate_screen.dart';
import 'settings_screen.dart';

/// メインナビゲーション画面。
/// 下部にボトムナビゲーションバーを持ち、こころトークとスケジュールの画面を切り替えます。
/// 「せってい」をタップした際は、子どもが誤って変更しないように保護者ゲート画面を表示します。
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const CommBoardScreen(),
    const ScheduleScreen(),
  ];

  void _onItemTapped(int index) {
    if (index == 2) {
      // 「せってい」がタップされた場合は、保護者ゲート画面へ遷移する
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => const ParentGateScreen(
            destinationScreen: SettingsScreen(),
          ),
        ),
      );
    } else {
      setState(() {
        _selectedIndex = index;
      });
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
            icon: Icon(Icons.assignment_outlined),
            activeIcon: Icon(Icons.assignment),
            label: 'スケジュール',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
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
