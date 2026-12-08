import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../core/widgets/pattern_painters.dart';
import '../../core/widgets/share_card_studio.dart';
import '../favorites/favorites_provider.dart';
import '../surahs/surah_list_screen.dart';
import 'kuran_audio_controller.dart';
import 'quran_repository.dart';

/// 114 Sure Kur'an Okuma & Kesintisiz (Continuous) Dinleme Ekranı:
/// - Üstte tek dokunuşluk `Sûreyi Dinle` butonu + herhangi bir ayetten kesintisiz devam
/// - Her ayet bitiminde otomatik sıradaki ayete geçiş + `Scrollable.ensureVisible`
/// - Altta yapışkan Mini Kur'an Oynatıcı Barı (`Önceki | Oynat/Duraklat | Sonraki`, hız, tekrar)
class SurahReaderScreen extends ConsumerStatefulWidget {
  const SurahReaderScreen({
    super.key,
    required this.surah,
  });

  final SurahInfo surah;

  @override
  ConsumerState<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends ConsumerState<SurahReaderScreen> {
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _ayahKeys = <int, GlobalKey>{};
  SurahContentResult? _result;
  bool _loading = true;
  bool _showTransliteration = true;
  double _arabicFontSize = 26;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_loadSurah);
  }

  Future<void> _loadSurah() async {
    final SurahContentResult res =
        await ref.read(quranRepositoryProvider).loadSurah(widget.surah.number);
    await ref
        .read(quranProgressProvider.notifier)
        .saveLastRead(widget.surah.number, 1);
    if (!mounted) return;
    setState(() {
      _result = res;
      _loading = false;
      _ayahKeys.clear();
      for (final QuranAyah a in res.ayahs) {
        _ayahKeys[a.numberInSurah] = GlobalKey();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToAyah(int ayahNumberInSurah) {
    final GlobalKey? key = _ayahKeys[ayahNumberInSurah];
    final BuildContext? ctx = key?.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
      alignment: 0.22,
    );
  }

  Future<void> _playFromAyah(int startIndex, QuranReciter reciter) async {
    final List<QuranAyah> ayahs = _result?.ayahs ?? const <QuranAyah>[];
    if (ayahs.isEmpty) return;
    HapticFeedback.lightImpact();
    final KuranAudioController ctrl =
        ref.read(kuranAudioControllerProvider.notifier);
    final KuranAudioState st = ref.read(kuranAudioControllerProvider);
    final QuranAyah target = ayahs[startIndex.clamp(0, ayahs.length - 1)];

    if (st.isAyahActive(widget.surah.number, target.numberInSurah)) {
      await ctrl.togglePauseResume();
      return;
    }

    await ctrl.playSurah(
      surah: widget.surah,
      ayahs: ayahs,
      startIndex: startIndex,
      reciter: reciter,
    );
  }

  String _repeatLabel(QuranRepeatMode mode, AppL10n l10n) => switch (mode) {
        QuranRepeatMode.off => l10n.t('quranRepeatOff'),
        QuranRepeatMode.ayah => l10n.t('quranRepeatAyah'),
        QuranRepeatMode.surah => l10n.t('quranRepeatSurah'),
      };

  IconData _repeatIcon(QuranRepeatMode mode) => switch (mode) {
        QuranRepeatMode.off => Icons.repeat_rounded,
        QuranRepeatMode.ayah => Icons.repeat_one_rounded,
        QuranRepeatMode.surah => Icons.repeat_on_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppColorTokens tokens = AppColorTokens.of(context);
    final AppLanguage lang = ref.watch(appLanguageProvider);
    final AppL10n l10n = AppL10n(lang);
    final QuranProgressState progress = ref.watch(quranProgressProvider);
    final KuranAudioState qAudio = ref.watch(kuranAudioControllerProvider);
    final FavoritesState favorites = ref.watch(favoritesControllerProvider);
    final bool isDark = theme.brightness == Brightness.dark;

    // Aktif ayet değiştiğinde otomatik yumuşak kaydırma (`Scrollable.ensureVisible`)
    ref.listen<KuranAudioState>(kuranAudioControllerProvider,
        (KuranAudioState? prev, KuranAudioState next) {
      if (next.surahNumber == widget.surah.number &&
          next.currentAyah != null &&
          (prev?.currentIndex != next.currentIndex ||
              prev?.surahNumber != next.surahNumber)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && next.currentAyah != null) {
            _scrollToAyah(next.currentAyah!.numberInSurah);
          }
        });
      }
    });

    final bool thisSurahActive =
        qAudio.hasActiveSession && qAudio.surahNumber == widget.surah.number;
    final bool thisSurahPlaying =
        thisSurahActive && qAudio.isPlaying && !qAudio.isPaused;

    return Scaffold(
      key: const ValueKey<String>('surah_reader_screen'),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.surah.number}. ${widget.surah.turkishName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '${widget.surah.revelationType} · ${widget.surah.verseCount} ayet',
              style: theme.textTheme.labelSmall?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Latin okunuşu aç/kapa',
            icon: Icon(
              _showTransliteration
                  ? Icons.subtitles_rounded
                  : Icons.subtitles_off_outlined,
            ),
            onPressed: () =>
                setState(() => _showTransliteration = !_showTransliteration),
          ),
          IconButton(
            tooltip: 'Yazıyı küçült',
            icon: const Icon(Icons.text_decrease_rounded),
            onPressed: () => setState(
              () => _arabicFontSize = (_arabicFontSize - 2).clamp(20, 38),
            ),
          ),
          IconButton(
            tooltip: 'Yazıyı büyüt',
            icon: const Icon(Icons.text_increase_rounded),
            onPressed: () => setState(
              () => _arabicFontSize = (_arabicFontSize + 2).clamp(20, 38),
            ),
          ),
        ],
      ),
      body: AmbientGeometricBackdrop(
        patternOpacity: isDark ? 0.045 : 0.04,
        child: Column(
          children: [
            // Üst Şerit: Tek dokunuşluk `Sûreyi Dinle` + 3 Kâri seçici
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: BoxDecoration(
                color: tokens.surface.withValues(alpha: 0.94),
                boxShadow: AppShadows.softCard(theme.brightness),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      AppTactileScale(
                        key: const ValueKey<String>('surah_play_all_btn'),
                        borderRadius: 99,
                        pressedScale: 0.96,
                        onTap: _loading
                            ? null
                            : () {
                                if (thisSurahActive) {
                                  ref
                                      .read(
                                        kuranAudioControllerProvider.notifier,
                                      )
                                      .togglePauseResume();
                                } else {
                                  _playFromAyah(0, progress.reciter);
                                }
                              },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: tokens.primaryLinearGradient,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                thisSurahPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                size: 19,
                                color: tokens.onAccent,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                thisSurahPlaying
                                    ? l10n.t('quranPauseSurahBtn')
                                    : (thisSurahActive
                                        ? l10n.t('quranResumeSurahBtn')
                                        : l10n.t('quranListenSurahBtn')),
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: tokens.onAccent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SizedBox(
                          height: 36,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: QuranReciter.values.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 6),
                            itemBuilder: (_, int i) {
                              final QuranReciter reciter =
                                  QuranReciter.values[i];
                              return AppPillChip(
                                key: ValueKey<String>(
                                  'reciter_${reciter.name}',
                                ),
                                label: reciter.displayName.split(' ').first,
                                selected: progress.reciter == reciter,
                                onTap: () {
                                  ref
                                      .read(quranProgressProvider.notifier)
                                      .setReciter(reciter);
                                  ref
                                      .read(
                                        kuranAudioControllerProvider.notifier,
                                      )
                                      .setReciter(reciter);
                                },
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Ayetler Listesi
            Expanded(
              child: _loading
                  ? const AppLoadingState()
                  : ListView.separated(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                      itemCount: _result?.ayahs.length ?? 0,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (BuildContext context, int index) {
                        final QuranAyah ayah = _result!.ayahs[index];
                        final String favId =
                            'quran_${widget.surah.number}_${ayah.numberInSurah}';
                        final bool isBookmarked =
                            favorites.contains(favId, FavoriteItemType.ayet);
                        final bool isActive = qAudio.isAyahActive(
                          widget.surah.number,
                          ayah.numberInSurah,
                        );
                        final bool isPlayingThis = qAudio.isAyahPlaying(
                          widget.surah.number,
                          ayah.numberInSurah,
                        );

                        return AnimatedContainer(
                          key: _ayahKeys[ayah.numberInSurah],
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: isActive
                                ? Color.lerp(
                                      tokens.surface,
                                      tokens.accentStart,
                                      isDark ? 0.22 : 0.12,
                                    ) ??
                                    tokens.surfaceElevated
                                : tokens.cardSurfaceForIndex(index),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: isActive
                                ? AppShadows.elevatedCard(theme.brightness)
                                : AppShadows.softCard(theme.brightness),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: isActive
                                          ? tokens.primaryLinearGradient
                                          : null,
                                      color: isActive
                                          ? null
                                          : tokens.accentStart
                                              .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      '${widget.surah.number}:${ayah.numberInSurah}',
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: isActive
                                            ? tokens.onAccent
                                            : tokens.accentStart,
                                        fontWeight: FontWeight.w800,
                                        fontFeatures: AppTheme.tabularFigures,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    key: ValueKey<String>(
                                      'ayah_play_${ayah.numberInSurah}',
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    icon: Icon(
                                      isPlayingThis
                                          ? Icons.pause_circle_filled_rounded
                                          : Icons.play_circle_fill_rounded,
                                      size: 28,
                                      color: tokens.accentStart,
                                    ),
                                    onPressed: () =>
                                        _playFromAyah(index, progress.reciter),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    icon: Icon(
                                      isBookmarked
                                          ? Icons.bookmark_rounded
                                          : Icons.bookmark_outline_rounded,
                                      color: tokens.accentEnd,
                                    ),
                                    onPressed: () => ref
                                        .read(
                                          favoritesControllerProvider.notifier,
                                        )
                                        .toggleFavorite(
                                          itemId: favId,
                                          itemType: FavoriteItemType.ayet,
                                          title:
                                              '${widget.surah.turkishName} Suresi, ${ayah.numberInSurah}. Ayet',
                                          body: ayah.mealFor(lang.code),
                                          sourceRef:
                                              '${widget.surah.turkishName}, ${widget.surah.number}:${ayah.numberInSurah}',
                                        ),
                                  ),
                                  QuickShareIconButton(
                                    key: ValueKey<String>(
                                      'ayah_quick_share_${ayah.numberInSurah}',
                                    ),
                                    size: 32,
                                    iconSize: 16,
                                    compact: true,
                                    payload: QuickSharePayload(
                                      categoryLabel:
                                          '${widget.surah.turkishName} Suresi',
                                      title:
                                          '${widget.surah.turkishName}, ${ayah.numberInSurah}. Ayet',
                                      body: ayah.mealFor(lang.code),
                                      sourceRef:
                                          "Kur'an-ı Kerim · ${widget.surah.number}:${ayah.numberInSurah}",
                                      arabicText: ayah.arabic,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                ayah.arabic,
                                textAlign: TextAlign.right,
                                textDirection: TextDirection.rtl,
                                style: AppTheme.arabicScriptStyle(
                                  fontSize: _arabicFontSize,
                                  height: 1.85,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              if (_showTransliteration &&
                                  ayah.transliteration.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  ayah.transliteration,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontStyle: FontStyle.italic,
                                    color: tokens.accentStart,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 6),
                              Text(
                                ayah.mealFor(lang.code),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  height: 1.48,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),

            // Yapışkan Alt Mini Kur'an Oynatıcı Barı (sürekli ayet akışı + hız + tekrar modu)
            if (qAudio.hasActiveSession)
              _StickyQuranMiniPlayerBar(
                key: const ValueKey<String>('kuran_mini_player_bar'),
                state: qAudio,
                l10n: l10n,
                repeatLabel: _repeatLabel(qAudio.repeatMode, l10n),
                repeatIcon: _repeatIcon(qAudio.repeatMode),
                onPrev: () =>
                    ref.read(kuranAudioControllerProvider.notifier).playPrevious(),
                onToggle: () => ref
                    .read(kuranAudioControllerProvider.notifier)
                    .togglePauseResume(),
                onNext: () =>
                    ref.read(kuranAudioControllerProvider.notifier).playNext(),
                onCycleSpeed: () {
                  final List<double> speeds = <double>[0.75, 1.0, 1.25];
                  final int cur = speeds.indexWhere(
                    (double s) => (s - qAudio.speed).abs() < 0.05,
                  );
                  final double next = speeds[(cur + 1) % speeds.length];
                  ref.read(kuranAudioControllerProvider.notifier).setSpeed(next);
                },
                onCycleRepeat: () => ref
                    .read(kuranAudioControllerProvider.notifier)
                    .cycleRepeatMode(),
                onClose: () =>
                    ref.read(kuranAudioControllerProvider.notifier).stop(),
              ),
          ],
        ),
      ),
    );
  }
}

class _StickyQuranMiniPlayerBar extends StatelessWidget {
  const _StickyQuranMiniPlayerBar({
    super.key,
    required this.state,
    required this.l10n,
    required this.repeatLabel,
    required this.repeatIcon,
    required this.onPrev,
    required this.onToggle,
    required this.onNext,
    required this.onCycleSpeed,
    required this.onCycleRepeat,
    required this.onClose,
  });

  final KuranAudioState state;
  final AppL10n l10n;
  final String repeatLabel;
  final IconData repeatIcon;
  final VoidCallback onPrev;
  final VoidCallback onToggle;
  final VoidCallback onNext;
  final VoidCallback onCycleSpeed;
  final VoidCallback onCycleRepeat;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppColorTokens tokens = AppColorTokens.of(context);
    final int ayahNo = state.currentAyah?.numberInSurah ?? 1;
    final int total = state.ayahs.length;
    final double progress =
        total > 0 ? ((state.currentIndex + 1) / total).clamp(0.0, 1.0) : 0.0;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: AppShadows.heroCard(theme.brightness),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // İnce ilerleme çizgisi
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(22)),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 3,
                backgroundColor: tokens.surfaceElevated,
                valueColor: AlwaysStoppedAnimation<Color>(tokens.accentStart),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${state.surahName} · $ayahNo / $total',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                            Text(
                              state.reciter.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Hız çipi (0.75x / 1x / 1.25x)
                      AppTactileScale(
                        key: const ValueKey<String>('kuran_mini_speed_btn'),
                        borderRadius: 99,
                        onTap: onCycleSpeed,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.surfaceElevated,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '${state.speed == 1.0 ? '1' : state.speed}x',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      // Tekrar modu çipi (Kapalı / Ayet / Sûre)
                      Tooltip(
                        message: repeatLabel,
                        child: AppTactileScale(
                          key: const ValueKey<String>('kuran_mini_repeat_btn'),
                          borderRadius: 99,
                          onTap: onCycleRepeat,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              gradient: state.repeatMode != QuranRepeatMode.off
                                  ? tokens.primaryLinearGradient
                                  : null,
                              color: state.repeatMode == QuranRepeatMode.off
                                  ? tokens.surfaceElevated
                                  : null,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  repeatIcon,
                                  size: 14,
                                  color: state.repeatMode != QuranRepeatMode.off
                                      ? tokens.onAccent
                                      : tokens.textPrimary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  repeatLabel,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color:
                                        state.repeatMode != QuranRepeatMode.off
                                            ? tokens.onAccent
                                            : tokens.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: l10n.t('close'),
                        onPressed: onClose,
                        icon: const Icon(Icons.close_rounded, size: 19),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        key: const ValueKey<String>('kuran_mini_prev_btn'),
                        tooltip: l10n.t('quranPrevAyah'),
                        onPressed: onPrev,
                        icon: const Icon(Icons.skip_previous_rounded, size: 26),
                      ),
                      const SizedBox(width: 12),
                      AppTactileScale(
                        key: const ValueKey<String>('kuran_mini_play_btn'),
                        borderRadius: 99,
                        onTap: onToggle,
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: tokens.primaryLinearGradient,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            state.isPlaying && !state.isPaused
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: tokens.onAccent,
                            size: 26,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                        key: const ValueKey<String>('kuran_mini_next_btn'),
                        tooltip: l10n.t('quranNextAyah'),
                        onPressed: onNext,
                        icon: const Icon(Icons.skip_next_rounded, size: 26),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
