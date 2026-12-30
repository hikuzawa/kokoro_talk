import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'storage_service.dart';

/// 音声読み上げ（TTS）を管理するハイブリッドサービス。
///
/// 1) プリセット絵カード40枚 × 4キャラクターは、Google Cloud TTS で事前生成した
///    自然な音声ファイル（assets/voices/）を完全オフラインで即時再生します。
/// 2) カスタムカードや複数カードの文章読み上げ（および音声ファイル未同梱時）は、
///    OS標準 TTS（Enhanced / Premium の高品質日本語音声を優先選択）へ自動でフォールバックします。
class TtsService {
  static const String _manifestAssetPath = 'assets/voices/manifest.json';
  static const String defaultCharacterId = 'oneesan';
  static const String systemVoiceId = 'system';
  static const Set<String> presetCharacterIds = {
    'oneesan',
    'oniisan',
    'anime',
    'ojisan',
  };

  /// プリセットカードのテキスト → カードID の逆引きマップ。
  static final Map<String, String> _presetTextToId = {
    for (final def in StorageService.presetCardDefinitions)
      def['name']!: def['id']!,
  };

  final FlutterTts _flutterTts = FlutterTts();
  AudioPlayer? _audioPlayer;
  final StorageService _storageService;

  AudioPlayer _getOrCreatePlayer() => _audioPlayer ??= AudioPlayer();

  /// manifest.json から読み込んだ { characterId: { cardId: 'voices/...' } }
  Map<String, Map<String, String>> _bundledVoiceFiles = {};
  String _previewText = 'こんにちは。いっしょにおはなししようね。';

  TtsService(this._storageService);

  /// TTSサービスの初期化。
  Future<void> init() async {
    await _loadVoiceManifest();
    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        await _flutterTts.setIosAudioCategory(
          IosTextToSpeechAudioCategory.playback,
          [
            IosTextToSpeechAudioCategoryOptions.mixWithOthers,
            IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
          ],
        );
        await _getOrCreatePlayer().setAudioContext(
          AudioContext(
            iOS: AudioContextIOS(
              category: AVAudioSessionCategory.playback,
              options: const {AVAudioSessionOptions.mixWithOthers},
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error configuring iOS audio session: $e');
    }

    try {
      final rate = _storageService.getSpeechRate();
      final pitch = _storageService.getSpeechPitch();
      final selectedVoice = _storageService.getSelectedTtsVoice();
      await _applyVoicePreset(selectedVoice, rate, pitch);
      debugPrint(
        'TTS Service initialized. rate=$rate pitch=$pitch voice=$selectedVoice bundledChars=${_bundledVoiceFiles.keys.toList()}',
      );
    } catch (e) {
      debugPrint('Error initializing TTS Service: $e');
    }
  }

  Future<void> _loadVoiceManifest() async {
    try {
      final raw = await rootBundle.loadString(_manifestAssetPath);
      final parsed = json.decode(raw);
      if (parsed is Map<String, dynamic>) {
        final preview = parsed['preview_text'];
        if (preview is String && preview.trim().isNotEmpty) {
          _previewText = preview.trim();
        }
        final files = parsed['files'];
        if (files is Map) {
          final loaded = <String, Map<String, String>>{};
          for (final entry in files.entries) {
            final charId = entry.key.toString();
            final val = entry.value;
            if (val is Map) {
              loaded[charId] = {
                for (final f in val.entries)
                  f.key.toString(): f.value.toString(),
              };
            }
          }
          _bundledVoiceFiles = loaded;
        }
      }
    } catch (e) {
      debugPrint('Voice manifest unavailable (using OS TTS fallback): $e');
      _bundledVoiceFiles = {};
    }
  }

  /// 指定キャラクターに同梱済みのリアル音声があるか。
  bool hasBundledVoices(String? selectedVoice) {
    final charId = resolveCharacterId(selectedVoice);
    if (charId == null) return false;
    final map = _bundledVoiceFiles[charId];
    return map != null && map.isNotEmpty;
  }

  /// 保存された選択値から同梱キャラクターIDを解決します（'system' 等は null）。
  @visibleForTesting
  static String? resolveCharacterId(String? selectedVoice) {
    if (selectedVoice == null || selectedVoice.isEmpty) {
      return defaultCharacterId;
    }
    if (selectedVoice == systemVoiceId || selectedVoice == '標準音声（システムデフォルト）') {
      return null;
    }
    if (presetCharacterIds.contains(selectedVoice)) {
      return selectedVoice;
    }
    return null;
  }

  /// アプリの読み上げ速度設定（0.25〜1.0、標準0.5）を audioplayers の再生倍率に変換します。
  @visibleForTesting
  static double playbackRateFromSpeechRate(double speechRate) {
    final mapped = 0.7 + ((speechRate - 0.25) / 0.75) * 0.75;
    return mapped.clamp(0.65, 1.5);
  }

  /// プリセットカードに対応する同梱アセットパス（assets/ からの相対パス）を解決します。
  @visibleForTesting
  String? resolveBundledAssetPath({
    required String text,
    String? cardId,
    String? selectedVoice,
  }) {
    final charId = resolveCharacterId(selectedVoice);
    if (charId == null) return null;
    final charFiles = _bundledVoiceFiles[charId];
    if (charFiles == null || charFiles.isEmpty) return null;

    final key = (cardId != null && charFiles.containsKey(cardId))
        ? cardId
        : _presetTextToId[text.trim()];
    if (key == null) return null;
    return charFiles[key];
  }

  /// テスト用: マニフェスト内容を差し替えます。
  @visibleForTesting
  void debugSetBundledVoices(Map<String, Map<String, String>> files) {
    _bundledVoiceFiles = files;
  }

  /// テキストの音声読み上げを実行します。
  /// [cardId] が渡された場合は同梱プリセット音声を最優先で即時再生します。
  Future<void> speak(String text, {String? cardId}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final rate = _storageService.getSpeechRate();
    final pitch = _storageService.getSpeechPitch();
    final selectedVoice = _storageService.getSelectedTtsVoice();

    await stop();

    final assetRelPath = resolveBundledAssetPath(
      text: trimmed,
      cardId: cardId,
      selectedVoice: selectedVoice,
    );
    if (assetRelPath != null) {
      final played = await _playBundledAsset(assetRelPath, rate);
      if (played) return;
    }

    try {
      await _applyVoicePreset(selectedVoice, rate, pitch);
      await _flutterTts.speak(trimmed);
    } catch (e) {
      debugPrint('Error speaking text: $e');
    }
  }

  /// キャラクター選択時の試聴再生を行います。
  Future<void> previewVoice(String? selectedVoice) async {
    final rate = _storageService.getSpeechRate();
    final pitch = _storageService.getSpeechPitch();
    await stop();

    final charId = resolveCharacterId(selectedVoice);
    String? previewPath;
    if (charId != null) {
      final charFiles = _bundledVoiceFiles[charId];
      if (charFiles != null) {
        previewPath = charFiles['_preview'];
      }
    }
    if (previewPath != null) {
      final played = await _playBundledAsset(previewPath, rate);
      if (played) return;
    }

    try {
      await _applyVoicePreset(selectedVoice, rate, pitch);
      await _flutterTts.speak(_previewText);
    } catch (e) {
      debugPrint('Error previewing voice: $e');
    }
  }

  Future<bool> _playBundledAsset(String assetRelPath, double speechRate) async {
    try {
      final player = _getOrCreatePlayer();
      await player.play(AssetSource(assetRelPath));
      final playbackRate = playbackRateFromSpeechRate(speechRate);
      if ((playbackRate - 1.0).abs() > 0.04) {
        await player.setPlaybackRate(playbackRate);
      }
      return true;
    } catch (e) {
      debugPrint('Bundled audio failed ($assetRelPath), falling back to OS TTS: $e');
      return false;
    }
  }

  /// 読み上げ・再生中の音声を停止します。
  Future<void> stop() async {
    final player = _audioPlayer;
    if (player != null) {
      try {
        await player.stop();
      } catch (e) {
        debugPrint('Error stopping audio player: $e');
      }
    }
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

  /// 利用可能な日本語音声（ボイス）の名前リストを取得します（高品質順）。
  Future<List<String>> getAvailableJapaneseVoices() async {
    try {
      final grouped = await _getGroupedJapaneseVoices();
      final combined = <String>{
        ...(grouped['female'] ?? const <String>[]),
        ...(grouped['male'] ?? const <String>[]),
      }.toList();
      if (combined.isEmpty) {
        combined.add('標準音声（システムデフォルト）');
      }
      return combined;
    } catch (e) {
      debugPrint('Error getting voices: $e');
      return ['標準音声（システムデフォルト）'];
    }
  }

  /// ボイス（音声）を適用・保存します。
  Future<void> updateVoice(String? voiceName) async {
    try {
      await _storageService.saveSelectedTtsVoice(voiceName);
      final rate = _storageService.getSpeechRate();
      final pitch = _storageService.getSpeechPitch();
      await _applyVoicePreset(voiceName, rate, pitch);
    } catch (e) {
      debugPrint('Error setting voice: $e');
    }
  }

  /// キャラクターボイスのプリセット設定を OS TTS エンジンに適用します（フォールバック用）。
  Future<void> _applyVoicePreset(String? selectedVoice, double baseRate, double basePitch) async {
    double finalPitch = basePitch;
    double finalRate = baseRate;
    String? voiceToSet;

    final effective = (selectedVoice == null || selectedVoice.isEmpty)
        ? defaultCharacterId
        : selectedVoice;

    if (presetCharacterIds.contains(effective)) {
      final grouped = await _getGroupedJapaneseVoices();
      final femaleVoices = grouped['female'] ?? [];
      final maleVoices = grouped['male'] ?? [];

      if (effective == 'oneesan') {
        finalPitch = basePitch.clamp(0.9, 1.15);
        if (femaleVoices.isNotEmpty) voiceToSet = femaleVoices[0];
      } else if (effective == 'oniisan') {
        finalPitch = (basePitch * 0.94).clamp(0.75, 1.05);
        if (maleVoices.isNotEmpty) {
          voiceToSet = maleVoices[0];
        } else if (femaleVoices.isNotEmpty) {
          finalPitch = 0.78;
          voiceToSet = femaleVoices[0];
        }
      } else if (effective == 'anime') {
        finalPitch = (basePitch * 1.25).clamp(1.05, 1.45);
        finalRate = (baseRate * 1.06).clamp(0.2, 1.0);
        if (femaleVoices.length > 1) {
          voiceToSet = femaleVoices[1];
        } else if (femaleVoices.isNotEmpty) {
          voiceToSet = femaleVoices[0];
        }
      } else if (effective == 'ojisan') {
        finalPitch = (basePitch * 0.80).clamp(0.65, 0.95);
        finalRate = (baseRate * 0.92).clamp(0.2, 1.0);
        if (maleVoices.length > 1) {
          voiceToSet = maleVoices[1];
        } else if (maleVoices.isNotEmpty) {
          voiceToSet = maleVoices[0];
        }
      }
    } else if (effective != systemVoiceId && effective != '標準音声（システムデフォルト）') {
      voiceToSet = effective;
    }

    await _flutterTts.setSpeechRate(finalRate);
    await _flutterTts.setPitch(finalPitch);
    if (voiceToSet != null) {
      await _flutterTts.setVoice({'name': voiceToSet, 'locale': 'ja-JP'});
    } else {
      await _flutterTts.setLanguage('ja-JP');
    }
  }

  /// 音質スコア（Premium > Enhanced > その他）で日本語ボイスを優先ソートし、男女に分類します。
  Future<Map<String, List<String>>> _getGroupedJapaneseVoices() async {
    final List<Map<String, dynamic>> female = [];
    final List<Map<String, dynamic>> male = [];
    final List<Map<String, dynamic>> others = [];

    try {
      final List<dynamic>? voices = await _flutterTts.getVoices;
      if (voices != null) {
        for (final v in voices) {
          if (v is! Map) continue;
          final String? locale = v['locale']?.toString();
          final String? name = v['name']?.toString();
          if (locale == null || name == null) continue;
          final lowerLocale = locale.toLowerCase().replaceAll('_', '-');
          if (!(lowerLocale.startsWith('ja-jp') || lowerLocale.contains('ja'))) {
            continue;
          }

          final lowerName = name.toLowerCase();
          final lowerId = (v['identifier']?.toString() ?? '').toLowerCase();
          final lowerQuality = (v['quality']?.toString() ?? '').toLowerCase();
          final lowerGender = (v['gender']?.toString() ?? '').toLowerCase();
          final key = '$lowerName $lowerId';

          // ノベルティ音声（ロボット・ささやき等）は子ども向けAACから除外
          if (key.contains('novelty') ||
              key.contains('eloquence') ||
              key.contains('albert') ||
              key.contains('zarvox') ||
              key.contains('whisper')) {
            continue;
          }

          int score = 0;
          if (lowerQuality.contains('premium') || key.contains('premium')) {
            score += 300;
          } else if (lowerQuality.contains('enhanced') || key.contains('enhanced')) {
            score += 200;
          }
          if (key.contains('siri')) score += 150;
          if (key.contains('neural') || key.contains('natural') || key.contains('wavenet')) {
            score += 120;
          }
          if (key.contains('compact')) score -= 80;

          final entry = {'name': name, 'score': score};
          final isFemale = lowerGender == 'female' ||
              key.contains('female') ||
              key.contains('kyoko') ||
              key.contains('o-ren') ||
              key.contains('oren') ||
              key.contains('nanami') ||
              key.contains('jab') ||
              key.contains('jaf') ||
              key.contains('gbi') ||
              (key.contains('siri') && (key.contains('voice 1') || key.contains('voice 3')));
          final isMale = lowerGender == 'male' ||
              key.contains('male') ||
              key.contains('otoya') ||
              key.contains('hattori') ||
              key.contains('keita') ||
              key.contains('jad') ||
              key.contains('jac') ||
              key.contains('kbj') ||
              (key.contains('siri') && (key.contains('voice 2') || key.contains('voice 4')));

          if (isFemale && !isMale) {
            female.add(entry);
          } else if (isMale && !isFemale) {
            male.add(entry);
          } else {
            others.add(entry);
          }
        }
      }

      int byScoreDesc(Map<String, dynamic> a, Map<String, dynamic> b) =>
          (b['score'] as int).compareTo(a['score'] as int);
      female.sort(byScoreDesc);
      male.sort(byScoreDesc);
      others.sort(byScoreDesc);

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
      'female': female.map((e) => e['name'] as String).toList(),
      'male': male.map((e) => e['name'] as String).toList(),
    };
  }
}
