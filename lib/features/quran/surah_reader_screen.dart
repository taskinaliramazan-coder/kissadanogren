import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/audio_player_service.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/share_card_studio.dart';
import '../favorites/favorites_provider.dart';
import '../surahs/surah_list_screen.dart';
import 'quran_repository.dart';

/// Bölüm 5.3 — Doğrudan Uygulama İçinde Açılan 114 Sure Kur'an Okuma & Dinleme Ekranı:
/// - Sıfır dış web/Diyanet yönlendirmesi
/// - Harekeli Osmanî Arapça (Amiri), aç/kapa Latin okunuş, 4 dilde meal, A-/A+, ayet işaretleme, PNG kart
/// - 3 kâri seçimi, aktif ayeti vurgulama ve otomatik kaydırma, 0.75x–1.5x hız, 15/30/45 dk & Sure Sonu uyku zamanlayıcısı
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
  SurahContentResult? _result;
  bool _loading = true;
  bool _showTransliteration = true;
  double _arabicFontSize = 26;
  int? _activeAyahNumber;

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
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _playAyah(QuranAyah ayah, QuranReciter reciter) async {
    setState(() => _activeAyahNumber = ayah.numberInSurah);
    await ref
        .read(quranProgressProvider.notifier)
        .saveLastRead(widget.surah.number, ayah.numberInSurah);
    await ref.read(audioPlayerControllerProvider.notifier).togglePlay(
          contentId: 'quran_${widget.surah.number}_${ayah.numberInSurah}',
          audioUrl: ayah.audioUrlFor(reciter),
          fallbackText: ayah.trMeal,
          title: '${widget.surah.turkishName} • ${ayah.numberInSurah}. Ayet',
          subtitle: reciter.displayName,
          sourceTag: 'quran',
        );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final String langCode = ref.watch(appLanguageProvider).code;
    final QuranProgressState progress = ref.watch(quranProgressProvider);
    final AudioPlayerState audio = ref.watch(audioPlayerControllerProvider);
    final FavoritesState favorites = ref.watch(favoritesControllerProvider);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color copper =
        isDark ? AppColors.dawnCopperDark : AppColors.dawnCopper;

    return Scaffold(
      key: const ValueKey<String>('surah_reader_screen'),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.surah.number}. ${widget.surah.turkishName} Suresi',
              style: theme.textTheme.titleMedium,
            ),
            Text(
              '${widget.surah.revelationType} • ${widget.surah.verseCount} ayet',
              style: theme.textTheme.labelSmall,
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
      body: Column(
        children: [
          // Üst Kâri, Hız & Uyku Zamanlayıcısı Şeridi
          Container(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              border: Border(bottom: BorderSide(color: scheme.outline)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final QuranReciter reciter in QuranReciter.values)
                      ChoiceChip(
                        key: ValueKey<String>('reciter_${reciter.name}'),
                        visualDensity: VisualDensity.compact,
                        label: Text(reciter.displayName.split(' ').first),
                        selected: progress.reciter == reciter,
                        onSelected: (_) => ref
                            .read(quranProgressProvider.notifier)
                            .setReciter(reciter),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final double speed in const <double>[
                      0.75,
                      1.0,
                      1.25,
                      1.5,
                    ])
                      ActionChip(
                        visualDensity: VisualDensity.compact,
                        label: Text('${speed}x'),
                        onPressed: () => ref
                            .read(audioPlayerControllerProvider.notifier)
                            .setSpeed(speed),
                      ),
                    for (final int min in const <int>[15, 30, 45])
                      ActionChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          audio.sleepMinutes == min ? '$min dk ✓' : '$min dk',
                        ),
                        onPressed: () => ref
                            .read(audioPlayerControllerProvider.notifier)
                            .setSleepTimer(
                              audio.sleepMinutes == min ? null : min,
                            ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: Text('Sure hazırlanıyor...'))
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
                      final bool isActive =
                          _activeAyahNumber == ayah.numberInSurah ||
                              audio.isPlaying(favId);

                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isActive
                              ? scheme.primary.withValues(alpha: 0.08)
                              : scheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isActive ? copper : scheme.outline,
                            width: isActive ? 1.4 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        scheme.primary.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    '${widget.surah.number}:${ayah.numberInSurah}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: scheme.primary,
                                      fontWeight: FontWeight.w700,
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
                                    audio.isPlaying(favId)
                                        ? Icons.stop_circle_outlined
                                        : Icons.play_arrow_rounded,
                                    color: scheme.primary,
                                  ),
                                  onPressed: () =>
                                      _playAyah(ayah, progress.reciter),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    isBookmarked
                                        ? Icons.bookmark_rounded
                                        : Icons.bookmark_outline_rounded,
                                    color: copper,
                                  ),
                                  onPressed: () => ref
                                      .read(favoritesControllerProvider.notifier)
                                      .toggleFavorite(
                                        itemId: favId,
                                        itemType: FavoriteItemType.ayet,
                                        title:
                                            '${widget.surah.turkishName} Suresi, ${ayah.numberInSurah}. Ayet',
                                        body: ayah.mealFor(langCode),
                                        sourceRef:
                                            '${widget.surah.turkishName}, ${widget.surah.number}:${ayah.numberInSurah}',
                                      ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(Icons.image_outlined,
                                      size: 20),
                                  onPressed: () => ShareCardStudioSheet.open(
                                    context,
                                    categoryLabel:
                                        '${widget.surah.turkishName} Suresi',
                                    title:
                                        '${widget.surah.turkishName}, ${ayah.numberInSurah}. Ayet',
                                    body: ayah.mealFor(langCode),
                                    sourceRef:
                                        'Kur\'an-ı Kerim • ${widget.surah.number}:${ayah.numberInSurah}',
                                    arabicText: ayah.arabic,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              ayah.arabic,
                              textAlign: TextAlign.right,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontFamily: AppTheme.arabicFontFamily,
                                fontSize: _arabicFontSize,
                                height: 1.75,
                                color: scheme.onSurface,
                              ),
                            ),
                            if (_showTransliteration &&
                                ayah.transliteration.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                ayah.transliteration,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontStyle: FontStyle.italic,
                                  color: copper,
                                ),
                              ),
                            ],
                            const SizedBox(height: 6),
                            Text(
                              ayah.mealFor(langCode),
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
