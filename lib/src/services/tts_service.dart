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
      final rate = _storageService.getSpeechRate();
      final pitch = _storageService.getSpeechPitch();
      final selectedVoice = _storageService.getSelectedTtsVoice();

      await _applyVoicePreset(selectedVoice, rate, pitch);
      debugPrint('TTS Service initialized. speechRate: $rate, pitch: $pitch, voice: $selectedVoice');
    } catch (e) {
      debugPrint('Error initializing TTS Service: $e');
    }
  }

  /// テキストの音声読み上げを実行します。
  Future<void> speak(String text) async {
    if (text.isEmpty) return;
    try {
      final rate = _storageService.getSpeechRate();
      final pitch = _storageService.getSpeechPitch();
      final selectedVoice = _storageService.getSelectedTtsVoice();

      await _applyVoicePreset(selectedVoice, rate, pitch);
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
            jaVoiceNames.add(name);
          }
        }
      }
      if (jaVoiceNames.isEmpty) {
        jaVoiceNames.add('標準音声（システムデフォルト）');
      }
      return jaVoiceNames.toSet().toList();
    } catch (e) {
      debugPrint('Error getting voices: $e');
      return ['標準音声（システムデフォルト）'];
    }
  }

  /// ボイス（音声）を適用・保存します。
  Future<void> updateVoice(String? voiceName) async {
    try {
      await _storageService.saveSelectedTtsVoice(voiceName);
      if (voiceName == null || voiceName == '標準音声（システムデフォルト）') {
        await _flutterTts.setLanguage('ja-JP');
      } else if (voiceName != 'oneesan' && voiceName != 'oniisan' && voiceName != 'anime' && voiceName != 'ojisan') {
        await _flutterTts.setVoice({"name": voiceName, "locale": "ja-JP"});
      }
    } catch (e) {
      debugPrint('Error setting voice: $e');
    }
  }

  /// キャラクターボイスのプリセット設定を適用します。
  Future<void> _applyVoicePreset(String? selectedVoice, double baseRate, double basePitch) async {
    double finalPitch = basePitch;
    double finalRate = baseRate;
    String? voiceToSet;

    if (selectedVoice != null && _storageService.isPremium()) {
      if (selectedVoice == 'oneesan' || selectedVoice == 'oniisan' || selectedVoice == 'anime' || selectedVoice == 'ojisan') {
        // 日本語ボイスリストを取得して男女に分類
        final grouped = await _getGroupedJapaneseVoices();
        final femaleVoices = grouped['female'] ?? [];
        final maleVoices = grouped['male'] ?? [];

        if (selectedVoice == 'oneesan') {
          finalPitch = 1.25;
          if (femaleVoices.isNotEmpty) {
            voiceToSet = femaleVoices[0];
          }
        } else if (selectedVoice == 'oniisan') {
          finalPitch = 0.90;
          if (maleVoices.isNotEmpty) {
            voiceToSet = maleVoices[0];
          }
        } else if (selectedVoice == 'anime') {
          finalPitch = 1.55;
          finalRate = (baseRate * 1.1).clamp(0.1, 1.0);
          if (femaleVoices.length > 1) {
            voiceToSet = femaleVoices[1];
          } else if (femaleVoices.isNotEmpty) {
            voiceToSet = femaleVoices[0];
          }
        } else if (selectedVoice == 'ojisan') {
          finalPitch = 0.70;
          finalRate = (baseRate * 0.9).clamp(0.1, 1.0);
          if (maleVoices.length > 1) {
            voiceToSet = maleVoices[1];
          } else if (maleVoices.isNotEmpty) {
            voiceToSet = maleVoices[0];
          }
        }
      } else {
        // プリセット以外（OS個別のボイス名が指定されている場合）
        voiceToSet = selectedVoice;
      }
    }

    // 各パラメータをTTSエンジンに適用
    await _flutterTts.setSpeechRate(finalRate);
    await _flutterTts.setPitch(finalPitch);
    if (voiceToSet != null) {
      await _flutterTts.setVoice({"name": voiceToSet, "locale": "ja-JP"});
    } else {
      await _flutterTts.setLanguage('ja-JP');
    }
  }

  /// 利用可能な日本語音声をスキャンして、簡易的に男女に分類します。
  Future<Map<String, List<String>>> _getGroupedJapaneseVoices() async {
    final List<String> female = [];
    final List<String> male = [];
    final List<String> others = [];

    try {
      final List<dynamic>? voices = await _flutterTts.getVoices;
      if (voices != null) {
        for (var v in voices) {
          if (v is Map) {
            final String? locale = v['locale']?.toString();
            final String? name = v['name']?.toString();
            if (locale != null && name != null) {
              final lowerLocale = locale.toLowerCase().replaceAll('_', '-');
              if (lowerLocale.startsWith('ja-jp') || lowerLocale.contains('ja')) {
                final lowerName = name.toLowerCase();
                // 簡易キーワードによる男女判別
                if (lowerName.contains('female') || 
                    lowerName.contains('kyoko') || 
                    lowerName.contains('jab') || 
                    lowerName.contains('jaf') || 
                    lowerName.contains('gbi') ||
                    (lowerName.contains('siri') && (lowerName.contains('voice 1') || lowerName.contains('voice 3')))) {
                  female.add(name);
                } else if (lowerName.contains('male') || 
                           lowerName.contains('otoya') || 
                           lowerName.contains('jad') || 
                           lowerName.contains('jac') || 
                           lowerName.contains('kbj') ||
                           (lowerName.contains('siri') && (lowerName.contains('voice 2') || lowerName.contains('voice 4')))) {
                  male.add(name);
                } else {
                  others.add(name);
                }
              }
            }
          }
        }
      }

      // キーワードで分類されなかった日本語ボイスを交互に振り分ける
      for (int i = 0; i < others.length; i++) {
        if (i % 2 == 0) {
          female.add(others[i]);
        } else {
          male.add(others[i]);
        }
      }
    } catch (e) {
      debugPrint('Error grouping voices: $e');
    }

    return {
      'female': female,
      'male': male,
    };
  }
}
