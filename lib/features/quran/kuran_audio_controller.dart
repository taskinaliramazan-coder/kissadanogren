import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/audio_player_service.dart';
import '../surahs/surah_list_screen.dart';
import 'quran_repository.dart';

/// Kur'an-ı Kerim kesintisiz oynatma tekrar modu.
enum QuranRepeatMode {
  off,
  ayah,
  surah,
}

/// Tek bir değişmez (immutable) Kur'an oynatıcı durum anlık görüntüsü.
@immutable
class KuranAudioState {
  const KuranAudioState({
    this.surahNumber,
    this.surahName = '',
    this.ayahs = const <QuranAyah>[],
    this.currentIndex = 0,
    this.isPlaying = false,
    this.isPaused = false,
    this.speed = 1.0,
    this.repeatMode = QuranRepeatMode.off,
    this.reciter = QuranReciter.alafasy,
  });

  final int? surahNumber;
  final String surahName;
  final List<QuranAyah> ayahs;
  final int currentIndex;
  final bool isPlaying;
  final bool isPaused;
  final double speed;
  final QuranRepeatMode repeatMode;
  final QuranReciter reciter;

  bool get hasActiveSession =>
      surahNumber != null && ayahs.isNotEmpty && currentIndex < ayahs.length;

  QuranAyah? get currentAyah =>
      hasActiveSession ? ayahs[currentIndex] : null;

  bool isAyahActive(int sNum, int ayahNumInSurah) =>
      hasActiveSession &&
      surahNumber == sNum &&
      ayahs[currentIndex].numberInSurah == ayahNumInSurah;

  bool isAyahPlaying(int sNum, int ayahNumInSurah) =>
      isAyahActive(sNum, ayahNumInSurah) && isPlaying && !isPaused;

  KuranAudioState copyWith({
    int? surahNumber,
    String? surahName,
    List<QuranAyah>? ayahs,
    int? currentIndex,
    bool? isPlaying,
    bool? isPaused,
    double? speed,
    QuranRepeatMode? repeatMode,
    QuranReciter? reciter,
    bool clearSession = false,
  }) {
    if (clearSession) {
      return KuranAudioState(
        speed: speed ?? this.speed,
        repeatMode: repeatMode ?? this.repeatMode,
        reciter: reciter ?? this.reciter,
      );
    }
    return KuranAudioState(
      surahNumber: surahNumber ?? this.surahNumber,
      surahName: surahName ?? this.surahName,
      ayahs: ayahs ?? this.ayahs,
      currentIndex: currentIndex ?? this.currentIndex,
      isPlaying: isPlaying ?? this.isPlaying,
      isPaused: isPaused ?? this.isPaused,
      speed: speed ?? this.speed,
      repeatMode: repeatMode ?? this.repeatMode,
      reciter: reciter ?? this.reciter,
    );
  }
}

/// Kur'an-ı Kerim kesintisiz (continuous) ayet-sonrası otomatik ilerleyen oynatıcı.
/// Her ayet bittiğinde (`onPlaybackCompleted`) durmadan sıradaki ayete geçer;
/// tekrar modu (`Kapalı / Ayet Tekrar / Sûre Tekrar`) ve hız (`0.75x / 1x / 1.25x`) destekler.
class KuranAudioController extends Notifier<KuranAudioState> {
  int _playbackToken = 0;

  @override
  KuranAudioState build() {
    final ContentAudioService audioService =
        ref.read(contentAudioServiceProvider);
    ref.onDispose(() {
      _playbackToken++;
      audioService.setOnCompleted(null);
    });
    return const KuranAudioState();
  }

  Future<bool> playSurah({
    required SurahInfo surah,
    required List<QuranAyah> ayahs,
    int startIndex = 0,
    required QuranReciter reciter,
  }) async {
    if (ayahs.isEmpty) return false;
    final int safeIdx = startIndex.clamp(0, ayahs.length - 1);
    state = state.copyWith(
      surahNumber: surah.number,
      surahName: surah.turkishName,
      ayahs: List<QuranAyah>.unmodifiable(ayahs),
      currentIndex: safeIdx,
      reciter: reciter,
      isPlaying: true,
      isPaused: false,
    );
    return _playIndex(safeIdx);
  }

  Future<bool> _playIndex(int index) async {
    if (!state.hasActiveSession) return false;
    final int safeIdx = index.clamp(0, state.ayahs.length - 1);
    final int token = ++_playbackToken;
    final QuranAyah ayah = state.ayahs[safeIdx];
    final ContentAudioService service = ref.read(contentAudioServiceProvider);

    state = state.copyWith(
      currentIndex: safeIdx,
      isPlaying: true,
      isPaused: false,
    );

    if (state.surahNumber != null) {
      ref
          .read(quranProgressProvider.notifier)
          .saveLastRead(state.surahNumber!, ayah.numberInSurah);
    }

    service.setOnCompleted(() {
      if (!ref.mounted || _playbackToken != token) return;
      _handleAyahCompleted();
    });

    final AudioPlayMode mode = await service.playContent(
      audioUrl: ayah.audioUrlFor(state.reciter),
      fallbackText: ayah.trMeal,
    );
    if (!ref.mounted || _playbackToken != token) return false;
    if (mode == AudioPlayMode.unavailable) {
      state = state.copyWith(isPlaying: false, isPaused: true);
      return false;
    }
    await service.setSpeed(state.speed);
    return true;
  }

  void _handleAyahCompleted() {
    if (!state.hasActiveSession || state.isPaused) return;
    switch (state.repeatMode) {
      case QuranRepeatMode.ayah:
        _playIndex(state.currentIndex);
      case QuranRepeatMode.surah:
        final int nextIdx = (state.currentIndex + 1) % state.ayahs.length;
        _playIndex(nextIdx);
      case QuranRepeatMode.off:
        final int nextIdx = state.currentIndex + 1;
        if (nextIdx < state.ayahs.length) {
          _playIndex(nextIdx);
        } else {
          state = state.copyWith(isPlaying: false, isPaused: false);
        }
    }
  }

  /// Testlerde ve dış tetikleyicilerde deterministik ayet tamamlanma geçişi.
  @visibleForTesting
  void simulateAyahCompletedForTest() => _handleAyahCompleted();

  Future<void> playNext() async {
    if (!state.hasActiveSession) return;
    final int nextIdx = state.currentIndex + 1;
    if (nextIdx < state.ayahs.length) {
      await _playIndex(nextIdx);
    } else if (state.repeatMode == QuranRepeatMode.surah) {
      await _playIndex(0);
    }
  }

  Future<void> playPrevious() async {
    if (!state.hasActiveSession) return;
    final int prevIdx = state.currentIndex - 1;
    if (prevIdx >= 0) {
      await _playIndex(prevIdx);
    } else if (state.repeatMode == QuranRepeatMode.surah) {
      await _playIndex(state.ayahs.length - 1);
    }
  }

  Future<void> togglePauseResume() async {
    if (!state.hasActiveSession) return;
    final ContentAudioService service = ref.read(contentAudioServiceProvider);
    if (state.isPaused || !state.isPlaying) {
      if (!state.isPlaying) {
        await _playIndex(state.currentIndex);
      } else {
        await service.resume();
        state = state.copyWith(isPaused: false, isPlaying: true);
      }
    } else {
      await service.pause();
      state = state.copyWith(isPaused: true);
    }
  }

  Future<void> setSpeed(double speed) async {
    final double safe = speed.clamp(0.75, 1.5);
    state = state.copyWith(speed: safe);
    await ref.read(contentAudioServiceProvider).setSpeed(safe);
  }

  Future<void> setReciter(QuranReciter reciter) async {
    final bool wasPlaying = state.hasActiveSession && state.isPlaying && !state.isPaused;
    state = state.copyWith(reciter: reciter);
    if (wasPlaying) {
      await _playIndex(state.currentIndex);
    }
  }

  void cycleRepeatMode() {
    final QuranRepeatMode next = switch (state.repeatMode) {
      QuranRepeatMode.off => QuranRepeatMode.ayah,
      QuranRepeatMode.ayah => QuranRepeatMode.surah,
      QuranRepeatMode.surah => QuranRepeatMode.off,
    };
    state = state.copyWith(repeatMode: next);
  }

  Future<void> stop() async {
    _playbackToken++;
    final ContentAudioService service = ref.read(contentAudioServiceProvider);
    service.setOnCompleted(null);
    await service.stop();
    if (ref.mounted) {
      state = state.copyWith(clearSession: true);
    }
  }
}

final kuranAudioControllerProvider =
    NotifierProvider<KuranAudioController, KuranAudioState>(
  KuranAudioController.new,
);
