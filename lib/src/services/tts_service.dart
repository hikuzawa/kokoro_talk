import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'storage_service.dart';

/// 音声読み上げ（TTS）を管理するサービス。
///
/// FlutterTtsを利用してテキストの音声合成を行い、再生・一時停止・音量・速度・ピッチの設定を行います。
class TtsService {
  final FlutterTts _flutterTts = FlutterTts();
  final StorageService _storageService;

  TtsService(this._storageService);

  /// TTSサービスの初期化。
  /// StorageServiceから保存された読み上げ速度、ピッチ、選択ボイスを読み込み適用します。
  Future<void> init() async {
    try {
      // 言語を日本語に設定
      await _flutterTts.setLanguage('ja-JP');

      // 保存された設定値の読み込みと適用
      final rate = _storageService.getSpeechRate();
      final pitch = _storageService.getSpeechPitch();

      await _flutterTts.setSpeechRate(rate);
      await _flutterTts.setPitch(pitch);

      // ボイスの適用 (プレミアム会員のみ)
      final selectedVoice = _storageService.getSelectedTtsVoice();
      if (selectedVoice != null && _storageService.isPremium()) {
        await _flutterTts.setVoice({"name": selectedVoice, "locale": "ja-JP"});
      }

      debugPrint('TTS Service initialized. speechRate: $rate, pitch: $pitch, voice: $selectedVoice');
    } catch (e) {
      debugPrint('Error initializing TTS Service: $e');
    }
  }

  /// テキストの音声読み上げを実行します。
  Future<void> speak(String text) async {
    if (text.isEmpty) return;
    try {
      // 読み上げ前に最新の設定を反映する（設定画面から即時反映を考慮）
      final rate = _storageService.getSpeechRate();
      final pitch = _storageService.getSpeechPitch();
      await _flutterTts.setSpeechRate(rate);
      await _flutterTts.setPitch(pitch);

      // ボイスの適用 (プレミアム会員のみ)
      final selectedVoice = _storageService.getSelectedTtsVoice();
      if (selectedVoice != null && _storageService.isPremium()) {
        await _flutterTts.setVoice({"name": selectedVoice, "locale": "ja-JP"});
      } else {
        // 無料会員または設定なしの場合は言語をデフォルト指定
        await _flutterTts.setLanguage('ja-JP');
      }

      await _flutterTts.speak(text);
    } catch (e) {
      debugPrint('Error speaking text: $e');
    }
  }

  /// 読み上げを停止します。
  Future<void> stop() async {
    try {
      await _flutterTts.stop();
    } catch (e) {
      debugPrint('Error stopping TTS: $e');
    }
  }

  /// 音声速度（Speech Rate）を更新して保存します。
  Future<void> updateSpeechRate(double rate) async {
    try {
      await _flutterTts.setSpeechRate(rate);
      await _storageService.saveSpeechRate(rate);
    } catch (e) {
      debugPrint('Error updating speech rate: $e');
    }
  }

  /// 音声のピッチ（Pitch）を更新して保存します。
  Future<void> updateSpeechPitch(double pitch) async {
    try {
      await _flutterTts.setPitch(pitch);
      await _storageService.saveSpeechPitch(pitch);
    } catch (e) {
      debugPrint('Error updating speech pitch: $e');
    }
  }

  /// 利用可能な日本語音声（ボイス）の名前リストを取得します。
  Future<List<String>> getAvailableJapaneseVoices() async {
    try {
      final List<dynamic> voices = await _flutterTts.getVoices;
      final List<String> jaVoiceNames = [];
      for (var v in voices) {
        if (v is Map) {
          final String? locale = v['locale']?.toString();
          final String? name = v['name']?.toString();
          if (locale != null && name != null && (locale.toLowerCase().replaceAll('_', '-').startsWith('ja-jp') || locale.toLowerCase().contains('ja'))) {
            // 日本語のボイス名を追加
            jaVoiceNames.add(name);
          }
        }
      }
      if (jaVoiceNames.isEmpty) {
        jaVoiceNames.add('標準音声（システムデフォルト）');
      }
      return jaVoiceNames.toSet().toList(); // 重複排除
    } catch (e) {
      debugPrint('Error getting voices: $e');
      return ['標準音声（システムデフォルト）'];
    }
  }

  /// ボイス（音声）を適用・保存します。
  Future<void> updateVoice(String? voiceName) async {
    try {
      if (voiceName == null || voiceName == '標準音声（システムデフォルト）') {
        await _storageService.saveSelectedTtsVoice(null);
        await _flutterTts.setLanguage('ja-JP');
      } else {
        await _storageService.saveSelectedTtsVoice(voiceName);
        await _flutterTts.setVoice({"name": voiceName, "locale": "ja-JP"});
      }
    } catch (e) {
      debugPrint('Error setting voice: $e');
    }
  }
}
