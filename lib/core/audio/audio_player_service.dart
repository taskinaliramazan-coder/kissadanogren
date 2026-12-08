import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Sesli Kıssa, Kur'an ve Tesbihat oynatma sonucu.
enum AudioPlayMode {
  studioAudio,
  deviceTts,
  unavailable,
}

/// Ses oynatma servisi soyutlaması (testlerde deterministik olarak mocklanabilir).
abstract interface class ContentAudioService {
  void setOnCompleted(VoidCallback? callback);

  Future<AudioPlayMode> playContent({
    String? audioAsset,
    String? audioUrl,
    required String fallbackText,
  });

  Future<void> pause();
  Future<void> resume();
  Future<void> setSpeed(double speed);
  Future<void> stop();
}

/// Android yerel `MediaPlayer` (MP3) + Türkçe `TextToSpeech` + tık/yaprak sesi kanalı.
class PlatformContentAudioService implements ContentAudioService {
  PlatformContentAudioService() {
    _channel.setMethodCallHandler((MethodCall call) async {
      if (call.method == 'onPlaybackCompleted') {
        _onCompleted?.call();
      }
    });
  }

  static const MethodChannel _channel = MethodChannel('com.kissadanogren/audio');
  VoidCallback? _onCompleted;

  @override
  void setOnCompleted(VoidCallback? callback) {
    _onCompleted = callback;
  }

  @override
  Future<AudioPlayMode> playContent({
    String? audioAsset,
    String? audioUrl,
    required String fallbackText,
  }) async {
    // Yapay/robotik TTS sesi kesinlikle kullanılmaz; yalnızca telifsiz gerçek ses varlıkları ve
    // doğrulanmış HTTPS insan tilavet/ezan kayıtları oynatılır.
    if (audioAsset != null && audioAsset.trim().isNotEmpty) {
      try {
        final bool? ok = await _channel.invokeMethod<bool>(
          'playAsset',
          <String, Object?>{'assetPath': audioAsset.trim()},
        );
        if (ok == true) return AudioPlayMode.studioAudio;
      } catch (_) {}
    }

    if (audioUrl != null && audioUrl.trim().startsWith('https://')) {
      try {
        final bool? ok = await _channel.invokeMethod<bool>(
          'playUrl',
          <String, Object?>{'url': audioUrl.trim()},
        );
        if (ok == true) return AudioPlayMode.studioAudio;
      } catch (_) {}
    }

    return AudioPlayMode.unavailable;
  }

  /// Doğru cevap / eşleşme / başarı için yumuşak akustik tını çalar (sıfır yapay ses).
  static Future<void> playSuccessChimeSound() async {
    try {
      await _channel.invokeMethod<bool>('playSuccessChime');
    } catch (_) {}
  }

  /// Yanlış cevap / uyarı için belirgin farklı alçak tonlu ahşap/marimba ikili tını çalar.
  static Future<void> playWrongToneSound() async {
    try {
      await _channel.invokeMethod<bool>('playWrongTone');
    } catch (_) {}
  }

  @override
  Future<void> pause() async {
    try {
      await _channel.invokeMethod<bool>('pause');
    } catch (_) {}
  }

  @override
  Future<void> resume() async {
    try {
      await _channel.invokeMethod<bool>('resume');
    } catch (_) {}
  }

  @override
  Future<void> setSpeed(double speed) async {
    try {
      await _channel.invokeMethod<bool>(
        'setSpeed',
        <String, Object?>{'speed': speed.clamp(0.75, 1.5)},
      );
    } catch (_) {}
  }

  @override
  Future<void> stop() async {
    try {
      await _channel.invokeMethod<bool>('stop');
    } catch (_) {}
  }

  /// Takvim yaprağı koparılırken yumuşak kağıt yırtılma sesi çalar.
  static Future<void> playPaperTearSound() async {
    try {
      await _channel.invokeMethod<bool>('playPaperTear');
    } catch (_) {}
  }

  /// Tesbih taşı kaydırıldığında yumuşak taş/ahşap tık sesi çalar.
  static Future<void> playBeadClickSound() async {
    try {
      await _channel.invokeMethod<bool>('playBeadClick');
    } catch (_) {}
  }

  /// Düşük gecikmeli yerel `.wav` tesbih / hedef tınısı çalar (SoundPool).
  static Future<void> playTesbihAssetSound(String assetPath) async {
    if (assetPath.trim().isEmpty) return;
    try {
      final bool? ok = await _channel.invokeMethod<bool>(
        'playShortAsset',
        <String, Object?>{'assetPath': assetPath.trim()},
      );
      if (ok != true) {
        if (assetPath.contains('hedef')) {
          await playSuccessChimeSound();
        } else {
          await playBeadClickSound();
        }
      }
    } catch (_) {}
  }

  /// Oyun içi yerel `.wav` efektlerini çalar (doğru/yanlış kesinlikle ayrı tınıdadır).
  static Future<void> playGameAssetSound(String assetPath) async {
    if (assetPath.trim().isEmpty) return;
    try {
      final bool? ok = await _channel.invokeMethod<bool>(
        'playShortAsset',
        <String, Object?>{'assetPath': assetPath.trim()},
      );
      if (ok != true) {
        if (assetPath.contains('dogru') || assetPath.contains('zafer')) {
          await playSuccessChimeSound();
        } else if (assetPath.contains('yanlis') || assetPath.contains('sure')) {
          await playWrongToneSound();
        } else {
          await playBeadClickSound();
        }
      }
    } catch (_) {}
  }

  /// Tüm oyunlar için standart anlamlı ses kısayolları.
  static Future<void> playGameCorrect() =>
      playGameAssetSound('assets/audio/games/tabu_dogru.wav');

  static Future<void> playGameWrong() =>
      playGameAssetSound('assets/audio/games/tabu_yanlis.wav');

  static Future<void> playGamePass() =>
      playGameAssetSound('assets/audio/games/tabu_pas.wav');

  static Future<void> playGameTimeUp() =>
      playGameAssetSound('assets/audio/games/tabu_sure_bitti.wav');

  static Future<void> playGameWheelTick() =>
      playGameAssetSound('assets/audio/games/usturlap_tik.wav');

  static Future<void> playGameCardFlip() =>
      playGameAssetSound('assets/audio/games/oyun_kart_cevir.wav');

  static Future<void> playGameVictory() =>
      playGameAssetSound('assets/audio/games/oyun_zafer.wav');

  static Future<void> playGameTap() =>
      playGameAssetSound('assets/audio/games/oyun_secim_tik.wav');
}

final contentAudioServiceProvider = Provider<ContentAudioService>(
  (ref) => PlatformContentAudioService(),
);

@immutable
class AudioPlayerState {
  const AudioPlayerState({
    this.activeContentId,
    this.activeMode,
    this.title = '',
    this.subtitle = '',
    this.sourceTag = '',
    this.isPaused = false,
    this.speed = 1.0,
    this.sleepMinutes,
  });

  final String? activeContentId;
  final AudioPlayMode? activeMode;
  final String title;
  final String subtitle;
  final String sourceTag; // quran | kissa | tesbihat
  final bool isPaused;
  final double speed;
  final int? sleepMinutes;

  bool get hasActiveSession => activeContentId != null;
  bool isPlaying(String contentId) =>
      activeContentId == contentId && !isPaused;

  AudioPlayerState copyWith({
    String? activeContentId,
    bool clearActive = false,
    AudioPlayMode? activeMode,
    String? title,
    String? subtitle,
    String? sourceTag,
    bool? isPaused,
    double? speed,
    int? sleepMinutes,
    bool clearSleep = false,
  }) {
    return AudioPlayerState(
      activeContentId:
          clearActive ? null : (activeContentId ?? this.activeContentId),
      activeMode: clearActive ? null : (activeMode ?? this.activeMode),
      title: clearActive ? '' : (title ?? this.title),
      subtitle: clearActive ? '' : (subtitle ?? this.subtitle),
      sourceTag: clearActive ? '' : (sourceTag ?? this.sourceTag),
      isPaused: clearActive ? false : (isPaused ?? this.isPaused),
      speed: speed ?? this.speed,
      sleepMinutes:
          clearSleep || clearActive ? null : (sleepMinutes ?? this.sleepMinutes),
    );
  }
}

class AudioPlayerController extends Notifier<AudioPlayerState> {
  Timer? _sleepTimer;

  @override
  AudioPlayerState build() {
    final ContentAudioService service = ref.watch(contentAudioServiceProvider);
    service.setOnCompleted(() {
      if (ref.mounted) {
        _cancelSleepTimer();
        state = const AudioPlayerState();
      }
    });
    ref.onDispose(() {
      _cancelSleepTimer();
      service.setOnCompleted(null);
      service.stop();
    });
    return const AudioPlayerState();
  }

  void _cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
  }

  Future<AudioPlayMode> togglePlay({
    required String contentId,
    String? audioAsset,
    String? audioUrl,
    required String fallbackText,
    String title = 'Sesli Anlatım',
    String subtitle = 'Kıssadan Öğren',
    String sourceTag = 'kissa',
  }) async {
    final ContentAudioService service = ref.read(contentAudioServiceProvider);
    if (state.activeContentId == contentId) {
      if (!state.isPaused) {
        await stop();
        return AudioPlayMode.unavailable;
      }
    }

    final AudioPlayMode mode = await service.playContent(
      audioAsset: audioAsset,
      audioUrl: audioUrl,
      fallbackText: fallbackText,
    );
    if (!ref.mounted) return mode;
    if (mode != AudioPlayMode.unavailable) {
      await service.setSpeed(state.speed);
      state = state.copyWith(
        activeContentId: contentId,
        activeMode: mode,
        title: title,
        subtitle: subtitle,
        sourceTag: sourceTag,
        isPaused: false,
      );
    } else {
      state = const AudioPlayerState();
    }
    return mode;
  }

  Future<void> togglePauseResume() async {
    if (!state.hasActiveSession) return;
    final ContentAudioService service = ref.read(contentAudioServiceProvider);
    if (state.isPaused) {
      await service.resume();
      state = state.copyWith(isPaused: false);
    } else {
      await service.pause();
      state = state.copyWith(isPaused: true);
    }
  }

  Future<void> setSpeed(double speed) async {
    final double safe = speed.clamp(0.75, 1.5);
    await ref.read(contentAudioServiceProvider).setSpeed(safe);
    if (ref.mounted) {
      state = state.copyWith(speed: safe);
    }
  }

  void setSleepTimer(int? minutes) {
    _cancelSleepTimer();
    if (minutes == null || minutes <= 0) {
      state = state.copyWith(clearSleep: true);
      return;
    }
    state = state.copyWith(sleepMinutes: minutes);
    _sleepTimer = Timer(Duration(minutes: minutes), () {
      if (ref.mounted) {
        stop();
      }
    });
  }

  Future<void> stop() async {
    _cancelSleepTimer();
    await ref.read(contentAudioServiceProvider).stop();
    if (ref.mounted) {
      state = AudioPlayerState(speed: state.speed);
    }
  }
}

final audioPlayerControllerProvider =
    NotifierProvider<AudioPlayerController, AudioPlayerState>(
  AudioPlayerController.new,
);
