import 'package:flutter/material.dart';
import '../services/storage_service.dart';

/// アプリ全体のテーマカラー状態を管理し、変更を通知するプロバイダー。
class ThemeProvider extends ChangeNotifier {
  final StorageService _storageService;
  String _themeColorName = 'pastel';

  ThemeProvider(this._storageService) {
    _themeColorName = _storageService.getThemeColor();
  }

  String get themeColorName => _themeColorName;

  /// テーマカラーを更新し、保存したのち状態を通知します。
  void setThemeColor(String colorName) async {
    _themeColorName = colorName;
    await _storageService.saveThemeColor(colorName);
    notifyListeners();
  }
}
