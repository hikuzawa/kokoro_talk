import 'package:flutter/material.dart';
import 'package:vibration/vibration.dart';
import '../models/mood_entry.dart';
import '../services/storage_service.dart';

/// アプリ全体のデータフローと状態管理を司るMoodProvider。
/// ローカルDB（StorageService）との通信、ハプティクス制御、状態更新の通知を担います。
class MoodProvider extends ChangeNotifier {
  final StorageService _storageService;
  List<MoodEntry> _entries = [];
  bool _isLoading = true;

  // 最後にバイブレーションした閾値（連続したハプティクスの発生制限用）
  double _lastVibratedValue = 3.0;

  MoodProvider(this._storageService);

  List<MoodEntry> get entries => _entries;
  bool get isLoading => _isLoading;

  /// アプリ起動時のデータロード初期化
  Future<void> loadEntries() async {
    _isLoading = true;
    notifyListeners();

    try {
      _entries = _storageService.getAllEntries();
    } catch (e) {
      debugPrint('Error loading entries in provider: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 感情レベルが変化した際にハプティクスを実行する
  /// スライダーの値が0.2以上変化した時、または整数境界を越えた時に軽い振動を発生させる
  Future<void> triggerHapticFeedback(double currentValue) async {
    final diff = (currentValue - _lastVibratedValue).abs();
    final crossedInteger = currentValue.floor() != _lastVibratedValue.floor();

    if (diff >= 0.25 || crossedInteger) {
      _lastVibratedValue = currentValue;
      
      try {
        final hasVibrator = await Vibration.hasVibrator();
        if (hasVibrator) {
          // 非常に微細で心地よい振動（iOS/Android両対応を考慮）
          if (crossedInteger) {
            // 整数境界をまたいだ時はやや強めのノック
            await Vibration.vibrate(duration: 12, amplitude: 180);
          } else {
            // スライド中の軽いクリック感
            await Vibration.vibrate(duration: 5, amplitude: 90);
          }
        }
      } catch (e) {
        // エミュレータ等のバイブレーション未対応環境でのクラッシュ防止
        debugPrint('Vibration ignored: $e');
      }
    }
  }

  /// 記録保存完了時の豊かなハプティクスフィードバック
  Future<void> triggerSuccessHaptic() async {
    try {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator) {
        // 成功を告げる2回のパルス振動（タタッ）
        await Vibration.vibrate(duration: 50, amplitude: 128);
        await Future.delayed(const Duration(milliseconds: 100));
        await Vibration.vibrate(duration: 80, amplitude: 255);
      }
    } catch (e) {
      debugPrint('Success vibration ignored: $e');
    }
  }

  /// 新しい感情エントリーを追加または既存のエントリーを更新する
  Future<void> addOrUpdateEntry(MoodEntry entry) async {
    // リストを即座に更新してUIを楽観的に書き換える
    final index = _entries.indexWhere((e) => e.id == entry.id);
    if (index >= 0) {
      _entries[index] = entry;
    } else {
      _entries.insert(0, entry);
    }
    
    // 日時順に並び替え
    _entries.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    notifyListeners();

    // 非同期でDBに保存
    await _storageService.saveEntry(entry);
    
    // 成功通知用のハプティクス
    await triggerSuccessHaptic();
  }

  /// エントリーを削除する
  Future<void> removeEntry(String id) async {
    _entries.removeWhere((e) => e.id == id);
    notifyListeners();
    await _storageService.deleteEntry(id);
  }

  /// すべての履歴をクリアする（リセット機能）
  Future<void> clearHistory() async {
    _entries.clear();
    notifyListeners();
    await _storageService.clearAll();
  }
}
