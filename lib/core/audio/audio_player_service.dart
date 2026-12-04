import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Sesli Kıssa ve Günlük Bilgi oynatma sonucu.
enum AudioPlayMode {
  /// Gömülü veya uzak MP3 ses kaydı oynatılıyor.
  studioAudio,

  /// Cihazın yerleşik Türkçe sesli okuma motoru (TTS) ile okunuyor.
  deviceTts,

  /// Ses oynatılamadı.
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

  Future<void> stop();
}

/// Android yerel `MediaPlayer` (MP3) + Türkçe `TextToSpeech` kanalını kullanan servis.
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
    // 1) Öncelik: Uygulama içi gömülü çevrimdışı stüdyo MP3 kaydı
    if (audioAsset != null && audioAsset.trim().isNotEmpty) {
      try {
        final bool? ok = await _channel.invokeMethod<bool>(
          'playAsset',
          <String, Object?>{'assetPath': audioAsset.trim()},
        );
        if (ok == true) return AudioPlayMode.studioAudio;
      } catch (_) {
        // Asset çalınamazsa sıradaki kaynağa geç
      }
    }

    // 2) İkinci öncelik: Uzak HTTPS MP3 kaydı
    if (audioUrl != null && audioUrl.trim().startsWith('https://')) {
      try {
        final bool? ok = await _channel.invokeMethod<bool>(
          'playUrl',
          <String, Object?>{'url': audioUrl.trim()},
        );
        if (ok == true) return AudioPlayMode.studioAudio;
      } catch (_) {
        // Ağ yoksa cihaz Türkçe sesli okuma yedeğine geç
      }
    }

    // 3) Evrensel çevrimdışı yedek: Cihazın Türkçe TTS motoru (ayet/hadis/söz/bilgi dahil)
    if (fallbackText.trim().isNotEmpty) {
      try {
        final bool? ok = await _channel.invokeMethod<bool>(
          'speakText',
          <String, Object?>{'text': fallbackText.trim()},
        );
        if (ok == true) return AudioPlayMode.deviceTts;
      } catch (_) {
        // Platform kanalı desteklenmiyorsa
      }
    }

    return AudioPlayMode.unavailable;
  }

  @override
  Future<void> stop() async {
    try {
      await _channel.invokeMethod<bool>('stop');
    } catch (_) {
      // Sessizce yoksay
    }
  }

  /// Takvim yaprağı koparılırken yumuşak kağıt yırtılma sesi çalar (sessiz modda susar).
  static Future<void> playPaperTearSound() async {
    try {
      await _channel.invokeMethod<bool>('playPaperTear');
    } catch (_) {
      // Test veya desteklenmeyen platformda sessizce geçer
    }
  }
}

final contentAudioServiceProvider = Provider<ContentAudioService>(
  (ref) => PlatformContentAudioService(),
);

@immutable
class AudioPlayerState {
  const AudioPlayerState({
    this.activeContentId,
    this.activeMode,
  });

  final String? activeContentId;
  final AudioPlayMode? activeMode;

  bool isPlaying(String contentId) => activeContentId == contentId;
}

class AudioPlayerController extends Notifier<AudioPlayerState> {
  @override
  AudioPlayerState build() {
    final ContentAudioService service = ref.watch(contentAudioServiceProvider);
    service.setOnCompleted(() {
      if (ref.mounted) {
        state = const AudioPlayerState();
      }
    });
    ref.onDispose(() {
      service.setOnCompleted(null);
      service.stop();
    });
    return const AudioPlayerState();
  }

  Future<AudioPlayMode> togglePlay({
    required String contentId,
    String? audioAsset,
    String? audioUrl,
    required String fallbackText,
  }) async {
    final ContentAudioService service = ref.read(contentAudioServiceProvider);
    if (state.isPlaying(contentId)) {
      await service.stop();
      state = const AudioPlayerState();
      return AudioPlayMode.unavailable;
    }

    final AudioPlayMode mode = await service.playContent(
      audioAsset: audioAsset,
      audioUrl: audioUrl,
      fallbackText: fallbackText,
    );
    if (!ref.mounted) return mode;
    if (mode != AudioPlayMode.unavailable) {
      state = AudioPlayerState(activeContentId: contentId, activeMode: mode);
    } else {
      state = const AudioPlayerState();
    }
    return mode;
  }

  Future<void> stop() async {
    await ref.read(contentAudioServiceProvider).stop();
    if (ref.mounted) {
      state = const AudioPlayerState();
    }
  }
}

final audioPlayerControllerProvider =
    NotifierProvider<AudioPlayerController, AudioPlayerState>(
  AudioPlayerController.new,
);
