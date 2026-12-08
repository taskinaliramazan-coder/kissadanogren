import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/audio_player_service.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/sharing/share_service.dart';
import '../../core/sharing/widget_card_capture.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/islamic_pattern_painter.dart';
import '../../core/widgets/brand_logo.dart';
import '../../core/widgets/share_card_studio.dart';
import '../daily_content/content_models.dart';
import '../daily_content/daily_content_provider.dart';
import '../prayer_times/prayer_times_models.dart';
import '../streak/spiritual_streak_provider.dart';
import 'calendar_leaf_provider.dart';

/// Klasik Türk duvar takvimi estetiğinde etkileşimli Yırtmalı Dijital Takvim Yaprağı:
/// - Üstte tırtıklı koparma çizgisi (`CalendarPerforationPainter`) ve mat altın perçinler
/// - Ön Yüz: Büyük serif Miladi + Hicri tarih, vakit özeti, günün hikmetli sözü, alt imza logo
/// - 3D Arka Yüz: Dokununca veya "Arka Yüzü Çevir" ile 3D dönme → Günün Kıssası + Günün Ayeti + Dinle
/// - Sola Sürükleyip Yırtma: Köşe kıvrılma animasyonu + `HapticFeedback.mediumImpact` + yumuşak kağıt sesi
/// - Sakla ("Saklanan Yapraklar" defteri) ve Görsel Olarak Paylaş (`RepaintBoundary` → PNG)
class TearOffCalendarCard extends ConsumerStatefulWidget {
  const TearOffCalendarCard({
    super.key,
    this.todayPrayer,
    this.cityName,
  });

  final DailyPrayerTimes? todayPrayer;
  final String? cityName;

  @override
  ConsumerState<TearOffCalendarCard> createState() =>
      _TearOffCalendarCardState();
}

class _TearOffCalendarCardState extends ConsumerState<TearOffCalendarCard>
    with TickerProviderStateMixin {
  late final AnimationController _flipController;
  late final AnimationController _tearController;
  final GlobalKey _captureKey = GlobalKey();

  bool _showingBack = false;
  double _dragOffsetX = 0.0;
  bool _isTearing = false;
  bool _isSharingPng = false;
  String? _playingAudioId;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _tearController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
  }

  @override
  void dispose() {
    if (_playingAudioId != null) {
      ref.read(contentAudioServiceProvider).stop();
    }
    _flipController.dispose();
    _tearController.dispose();
    super.dispose();
  }

  void _toggleFlip() {
    if (_isTearing) return;
    HapticFeedback.selectionClick();
    if (_showingBack) {
      _flipController.reverse();
    } else {
      _flipController.forward();
      ref
          .read(spiritualStreakProvider.notifier)
          .recordActivity(SpiritualActivity.kissaRead);
    }
    setState(() => _showingBack = !_showingBack);
  }

  Future<void> _tearToNextDay(List<String> dates, int currentIndex) async {
    if (_isTearing || dates.length < 2) return;
    setState(() => _isTearing = true);
    unawaited(HapticFeedback.mediumImpact());
    unawaited(PlatformContentAudioService.playPaperTearSound());

    await _tearController.forward(from: 0);
    if (!mounted) return;

    final int nextIndex = (currentIndex + 1) % dates.length;
    ref
        .read(dailyContentControllerProvider.notifier)
        .selectDate(dates[nextIndex]);
    await ref
        .read(spiritualStreakProvider.notifier)
        .recordActivity(SpiritualActivity.calendarTear);

    if (!mounted) return;
    if (_showingBack) {
      _flipController.value = 0;
      _showingBack = false;
    }
    _tearController.value = 0;
    setState(() {
      _dragOffsetX = 0;
      _isTearing = false;
    });
  }

  Future<void> _toggleSaveLeaf(SavedCalendarLeaf leaf) async {
    final bool saved =
        await ref.read(savedCalendarLeavesProvider.notifier).toggleLeaf(leaf);
    if (!mounted) return;
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(duration: const Duration(seconds: 2), 
          content: Text(
            saved
                ? 'Takvim yaprağı Saklanan Yapraklar defterine eklendi'
                : 'Takvim yaprağı defterden çıkarıldı',
          ),
        ),
      );
  }

  Future<void> _shareAsPng(SavedCalendarLeaf leaf) async {
    if (_isSharingPng) return;
    setState(() => _isSharingPng = true);
    try {
      final Uint8List? pngBytes = await WidgetCardCapture.capturePng(
        _captureKey,
        pixelRatio: 2.6,
      );
      if (!mounted) return;
      if (pngBytes != null && pngBytes.isNotEmpty) {
        final ShareOutcome outcome =
            await ref.read(contentShareServiceProvider).shareImage(
                  bytes: pngBytes,
                  fileName: 'kissadan_takvim_${leaf.dateKey}.png',
                  text:
                      '${leaf.gregorianLabel}\n\n${leaf.quoteBody}\n— Kıssadan Öğren',
                  subject: 'Kıssadan Öğren — ${leaf.gregorianLabel}',
                );
        if (!mounted) return;
        final String msg = switch (outcome) {
          ShareOutcome.shared => 'Takvim yaprağı görsel olarak paylaşıldı',
          ShareOutcome.copiedFallback =>
            'Paylaşım menüsü bulunamadı, metin panoya kopyalandı',
          ShareOutcome.failed => 'Görsel paylaşımı şu an tamamlanamadı',
        };
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(duration: const Duration(seconds: 2), content: Text(msg)));
      } else {
        await ref.read(contentShareServiceProvider).shareText(
              text:
                  '${leaf.gregorianLabel}\n\n${leaf.quoteBody}\n— Kıssadan Öğren',
              subject: 'Kıssadan Öğren — ${leaf.gregorianLabel}',
            );
      }
    } finally {
      if (mounted) {
        setState(() => _isSharingPng = false);
      }
    }
  }

  Future<void> _toggleListen(DailyContentItem item) async {
    final ContentAudioService audio = ref.read(contentAudioServiceProvider);
    if (_playingAudioId == item.contentId) {
      await audio.stop();
      if (mounted) setState(() => _playingAudioId = null);
      return;
    }
    audio.setOnCompleted(() {
      if (mounted && _playingAudioId == item.contentId) {
        setState(() => _playingAudioId = null);
      }
    });
    setState(() => _playingAudioId = item.contentId);
    final AudioPlayMode mode = await audio.playContent(
      audioAsset: item.effectiveAudioAsset,
      audioUrl: item.audioUrl,
      fallbackText: item.spokenNarrationText,
    );
    if (!mounted) return;
    if (mode == AudioPlayMode.unavailable) {
      setState(() => _playingAudioId = null);
    }
  }

  void _openSavedLeavesNotebook(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _SavedLeavesNotebookSheet(),
    );
  }

  ({String day, String monthYear}) _splitTurkishDate(String dateKey) {
    final List<String> parts = dateKey.split('-');
    if (parts.length != 3) {
      return (day: '01', monthYear: formatTurkishShortDate(dateKey));
    }
    const List<String> months = <String>[
      'Ocak',
      'Şubat',
      'Mart',
      'Nisan',
      'Mayıs',
      'Haziran',
      'Temmuz',
      'Ağustos',
      'Eylül',
      'Ekim',
      'Kasım',
      'Aralık',
    ];
    final int? y = int.tryParse(parts[0]);
    final int? m = int.tryParse(parts[1]);
    final int? d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null || m < 1 || m > 12) {
      return (day: '01', monthYear: formatTurkishShortDate(dateKey));
    }
    return (day: d.toString().padLeft(2, '0'), monthYear: '${months[m - 1]} $y');
  }

  @override
  Widget build(BuildContext context) {
    final DailyContentState dailyState =
        ref.watch(dailyContentControllerProvider);
    final SavedCalendarLeavesState savedLeaves =
        ref.watch(savedCalendarLeavesProvider);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;

    final DailyContentBundle? bundle = dailyState.bundle;
    final List<String> dates = bundle?.cachedDateKeys ?? const <String>[];
    final String activeDateKey = dailyState.activeDateKey ??
        (dates.isNotEmpty ? dates.first : '2026-12-03');
    final int currentIndex =
        dates.isEmpty ? 0 : dates.indexOf(activeDateKey).clamp(0, dates.length - 1);
    final List<DailyContentItem> dayItems = dailyState.activeDateItems;

    final DailyContentItem? sozItem = dayItems
        .where((DailyContentItem i) => i.type == DailyContentType.soz)
        .firstOrNull;
    final DailyContentItem? ayetItem = dayItems
        .where((DailyContentItem i) => i.type == DailyContentType.ayet)
        .firstOrNull;
    final DailyContentItem? kissaItem = dayItems
        .where((DailyContentItem i) => i.type == DailyContentType.kissa)
        .firstOrNull;

    final ({String day, String monthYear}) splitDate =
        _splitTurkishDate(activeDateKey);
    final String gregorianFull = formatTurkishShortDate(activeDateKey);
    final String hijriLabel = (widget.todayPrayer?.hijriDate ?? '').trim().isNotEmpty
        ? widget.todayPrayer!.hijriDate
        : 'Hicrî Takvim';

    final SavedCalendarLeaf currentLeaf = SavedCalendarLeaf(
      dateKey: activeDateKey,
      gregorianLabel: gregorianFull,
      hijriLabel: hijriLabel,
      quoteTitle: sozItem?.title ?? 'Günün Hikmeti',
      quoteBody: sozItem?.body ??
          'Gönül kırmadan yaşamak, insanın dünyaya bırakabileceği en zarif izdir.',
      quoteSource: sozItem?.sourceRef ?? 'Kıssadan Öğren',
      kissaTitle: kissaItem?.title ?? 'Günün Kıssası',
      kissaBody: kissaItem?.body ??
          'Günün kıssası yükleniyor...',
      ayetBody: ayetItem != null
          ? '${ayetItem.body} (${ayetItem.sourceRef})'
          : '“Şüphesiz güçlükle beraber bir kolaylık vardır.” (İnşirâh, 94:5)',
      savedAtIso: DateTime.now().toIso8601String(),
    );

    final bool isSaved = savedLeaves.containsDate(activeDateKey);
    final double dragRatio = (_dragOffsetX.abs() / 160.0).clamp(0.0, 1.0);

    return Column(
      key: const ValueKey<String>('tear_off_calendar_card'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Üst başlık & Saklanan Yapraklar defteri kısayolu
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              'Günün Takvim Yaprağı',
              style: theme.textTheme.titleMedium,
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton.icon(
                  key: const ValueKey<String>('calendar_saved_notebook_button'),
                  onPressed: () => _openSavedLeavesNotebook(context),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  ),
                  icon:
                      const Icon(Icons.collections_bookmark_outlined, size: 17),
                  label: Text('Saklananlar (${savedLeaves.leaves.length})'),
                ),
                const SizedBox(width: 4),
                QuickShareIconButton(
                  key: const ValueKey<String>('calendar_quick_share_icon'),
                  size: 34,
                  iconSize: 17,
                  compact: true,
                  payload: QuickSharePayload(
                    categoryLabel: currentLeaf.hijriLabel,
                    title: currentLeaf.gregorianLabel,
                    body: currentLeaf.quoteBody,
                    sourceRef: currentLeaf.quoteSource,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),

        // Yırtılabilir + 3D Çevrilebilir Takvim Gövdesi
        GestureDetector(
          key: const ValueKey<String>('calendar_tear_gesture_area'),
          onHorizontalDragUpdate: (DragUpdateDetails details) {
            if (_isTearing || dates.length < 2) return;
            if (details.delta.dx < 0 || _dragOffsetX < 0) {
              setState(() {
                _dragOffsetX = (_dragOffsetX + details.delta.dx).clamp(-220.0, 0.0);
              });
            }
          },
          onHorizontalDragEnd: (DragEndDetails details) {
            if (_isTearing || dates.length < 2) return;
            final double velocity = details.primaryVelocity ?? 0;
            if (_dragOffsetX <= -78 || velocity <= -420) {
              _tearToNextDay(dates, currentIndex);
            } else {
              setState(() => _dragOffsetX = 0);
            }
          },
          child: AnimatedBuilder(
            animation: Listenable.merge(<Listenable>[_flipController, _tearController]),
            builder: (BuildContext context, Widget? child) {
              final double tearT = Curves.easeInCubic.transform(_tearController.value);
              final double totalDx = _dragOffsetX - (tearT * 380.0);
              final double totalDy = tearT * 42.0;
              final double tiltZ = (totalDx / 1200.0).clamp(-0.24, 0.0);
              final double peelAmount = math.max(dragRatio, tearT);

              final double flipAngle = _flipController.value * math.pi;
              final bool isBackVisible = flipAngle > (math.pi / 2);

              return Transform.translate(
                offset: Offset(totalDx, totalDy),
                child: Transform.rotate(
                  angle: tiltZ,
                  alignment: Alignment.topLeft,
                  child: Opacity(
                    opacity: (1.0 - tearT * 0.85).clamp(0.15, 1.0),
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0012)
                        ..rotateY(flipAngle),
                      child: RepaintBoundary(
                        key: _captureKey,
                        child: isBackVisible
                            ? Transform(
                                alignment: Alignment.center,
                                transform: Matrix4.identity()..rotateY(math.pi),
                                child: _CalendarBackFace(
                                  leaf: currentLeaf,
                                  kissaItem: kissaItem,
                                  ayetItem: ayetItem,
                                  isDark: isDark,
                                  isPlaying: kissaItem != null &&
                                      _playingAudioId == kissaItem.contentId,
                                  onToggleListen: kissaItem != null
                                      ? () => _toggleListen(kissaItem)
                                      : null,
                                  onFlipFront: _toggleFlip,
                                ),
                              )
                            : _CalendarFrontFace(
                                splitDate: splitDate,
                                leaf: currentLeaf,
                                todayPrayer: widget.todayPrayer,
                                cityName: widget.cityName,
                                isDark: isDark,
                                peelAmount: peelAmount,
                                onTapFlip: _toggleFlip,
                              ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),

        // Alt etkileşim çubuğu — yalın, kutusuz metin aksiyonları
        Wrap(
          spacing: 4,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton.icon(
              key: const ValueKey<String>('calendar_flip_button'),
              onPressed: _toggleFlip,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              ),
              icon: Icon(
                _showingBack
                    ? Icons.flip_to_front_rounded
                    : Icons.flip_to_back_rounded,
                size: 17,
              ),
              label: Text(_showingBack ? 'Ön Yüz' : 'Arka Yüz'),
            ),
            TextButton.icon(
              key: const ValueKey<String>('calendar_save_leaf_button'),
              onPressed: () => _toggleSaveLeaf(currentLeaf),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                foregroundColor: isSaved ? scheme.primary : null,
              ),
              icon: Icon(
                isSaved
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_outline_rounded,
                size: 17,
              ),
              label: Text(isSaved ? 'Saklandı' : 'Sakla'),
            ),
            TextButton.icon(
              key: const ValueKey<String>('calendar_share_png_button'),
              onPressed: _isSharingPng ? null : () => _shareAsPng(currentLeaf),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              ),
              icon: const Icon(Icons.image_outlined, size: 17),
              label: const Text('Görsel'),
            ),
            if (dates.length > 1)
              TextButton.icon(
                key: const ValueKey<String>('calendar_tear_next_button'),
                onPressed: _isTearing
                    ? null
                    : () => _tearToNextDay(dates, currentIndex),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
                icon: const Icon(Icons.chevron_right_rounded, size: 18),
                label: const Text('Yaprağı Yırt'),
              ),
          ],
        ),
      ],
    );
  }
}

class _CalendarFrontFace extends StatelessWidget {
  const _CalendarFrontFace({
    required this.splitDate,
    required this.leaf,
    required this.todayPrayer,
    required this.cityName,
    required this.isDark,
    required this.peelAmount,
    required this.onTapFlip,
  });

  final ({String day, String monthYear}) splitDate;
  final SavedCalendarLeaf leaf;
  final DailyPrayerTimes? todayPrayer;
  final String? cityName;
  final bool isDark;
  final double peelAmount;
  final VoidCallback onTapFlip;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Color paperBg = isDark ? AppColors.darkCard : AppColors.lightCream;
    final Color goldAccent =
        isDark ? AppColors.champagneGoldLight : AppColors.champagneGoldDeep;

    return InkWell(
      onTap: onTapFlip,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        decoration: BoxDecoration(
          color: paperBg,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: AppColors.champagneGold.withValues(alpha: isDark ? 0.36 : 0.55),
            width: 1.2,
          ),
          boxShadow: AppShadows.softCard(theme.brightness),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Üst klasik takvim cilt şeridi (perçinli)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF172520) : AppColors.deepSage,
                    ),
                    child: Row(
                      children: [
                        _RivetDot(color: AppColors.champagneGoldLight),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            leaf.hijriLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: AppColors.champagneGoldLight,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        _RivetDot(color: AppColors.champagneGoldLight),
                      ],
                    ),
                  ),
                  // İnce tırtıklı koparma çizgisi (perforasyon)
                  SizedBox(
                    height: 12,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: CalendarPerforationPainter(
                        holeColor: isDark
                            ? AppColors.darkSurface
                            : AppColors.sandCream,
                        dashColor: AppColors.champagneGold.withValues(alpha: 0.45),
                      ),
                    ),
                  ),
                  // Ana ön yüz içeriği
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Büyük serif gün numarası
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.champagneGold
                                    .withValues(alpha: isDark ? 0.14 : 0.16),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: AppColors.champagneGold
                                      .withValues(alpha: 0.42),
                                ),
                              ),
                              child: Text(
                                splitDate.day,
                                key: const ValueKey<String>(
                                  'calendar_leaf_day_number',
                                ),
                                style: theme.textTheme.displaySmall?.copyWith(
                                  fontFamily: AppTheme.displayFontFamily,
                                  fontSize: 36,
                                  fontWeight: FontWeight.w700,
                                  height: 1.0,
                                  color: scheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    splitDate.monthYear,
                                    style: theme.textTheme.headlineSmall?.copyWith(
                                      fontFamily: AppTheme.displayFontFamily,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    cityName != null
                                        ? '$cityName • Sola çekerek yaprağı yırtın'
                                        : 'Sola çekerek sıradaki güne geçin',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (todayPrayer != null) ...[
                          const SizedBox(height: 12),
                          Builder(
                            builder: (BuildContext context) {
                              final AppL10n l10n = AppL10n.fromContext(context);
                              return Container(
                                key: const ValueKey<String>(
                                  'calendar_leaf_six_prayers',
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.darkSoftSurface
                                      : AppColors.lightSoftSurface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: isDark
                                        ? AppColors.darkLine
                                        : AppColors.lightLine,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    for (final PrayerName p
                                        in PrayerName.values)
                                      Expanded(
                                        child: Column(
                                          key: ValueKey<String>(
                                            'calendar_leaf_prayer_${p.name}',
                                          ),
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                l10n.prayerName(p),
                                                maxLines: 1,
                                                style: theme
                                                    .textTheme.labelSmall
                                                    ?.copyWith(
                                                  fontSize: 9.5,
                                                  color:
                                                      scheme.onSurfaceVariant,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                todayPrayer!.timeFor(p),
                                                maxLines: 1,
                                                style: theme
                                                    .textTheme.labelSmall
                                                    ?.copyWith(
                                                  fontSize: 11,
                                                  color: scheme.onSurface,
                                                  fontWeight: FontWeight.w800,
                                                  fontFeatures:
                                                      AppTheme.tabularFigures,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                        const SizedBox(height: 14),
                        // Günün hikmetli sözü
                        Container(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            14,
                            12,
                            14,
                            12,
                          ),
                          decoration: BoxDecoration(
                            border: const BorderDirectional(
                              start: BorderSide(
                                color: AppColors.matteBrass,
                                width: 3,
                              ),
                            ),
                            color: AppColors.matteBrass
                                .withValues(alpha: isDark ? 0.08 : 0.09),
                            borderRadius: const BorderRadiusDirectional.only(
                              topEnd: Radius.circular(12),
                              bottomEnd: Radius.circular(12),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                leaf.quoteBody,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontFamily: AppTheme.displayFontFamily,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '— ${leaf.quoteSource}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: goldAccent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        // Alt köşe resmi Kıssadan Öğren imzası
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Text(
                              'Arka yüzde Günün Kıssası & Ayeti →',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const BrandLogo(size: 18),
                                const SizedBox(width: 6),
                                Text(
                                  'Kıssadan Öğren',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontFamily: AppTheme.displayFontFamily,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              // Sola sürükleme sırasında sağ alt kağıt kıvrılma gölgesi
              if (peelAmount > 0.02)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: CustomPaint(
                    size: Size(76 * peelAmount + 24, 76 * peelAmount + 24),
                    painter: _PaperCornerCurlPainter(
                      foldColor: isDark
                          ? AppColors.darkSoftSurface
                          : AppColors.sandCream,
                      shadowColor: Colors.black.withValues(alpha: 0.18),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CalendarBackFace extends StatelessWidget {
  const _CalendarBackFace({
    required this.leaf,
    required this.kissaItem,
    required this.ayetItem,
    required this.isDark,
    required this.isPlaying,
    this.onToggleListen,
    required this.onFlipFront,
  });

  final SavedCalendarLeaf leaf;
  final DailyContentItem? kissaItem;
  final DailyContentItem? ayetItem;
  final bool isDark;
  final bool isPlaying;
  final VoidCallback? onToggleListen;
  final VoidCallback onFlipFront;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Color goldAccent =
        isDark ? AppColors.champagneGoldLight : AppColors.champagneGoldDeep;

    return Container(
      key: const ValueKey<String>('calendar_back_face'),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCream,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.champagneGold.withValues(alpha: isDark ? 0.42 : 0.62),
          width: 1.3,
        ),
        boxShadow: AppShadows.softCard(theme.brightness),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(21),
        child: Padding(
          padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.history_edu_rounded,
                          size: 18, color: goldAccent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Arka Yüz • ${leaf.gregorianLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: goldAccent,
                          ),
                        ),
                      ),
                      if (onToggleListen != null)
                        IconButton(
                          tooltip: isPlaying ? 'Durdur' : 'Kıssayı Dinle',
                          visualDensity: VisualDensity.compact,
                          onPressed: onToggleListen,
                          icon: Icon(
                            isPlaying
                                ? Icons.stop_circle_outlined
                                : Icons.volume_up_outlined,
                            size: 20,
                            color: scheme.primary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    leaf.kissaTitle,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontFamily: AppTheme.displayFontFamily,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    leaf.kissaBody,
                    maxLines: 6,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkSoftSurface
                          : AppColors.sandCream,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.champagneGold.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Günün Ayeti',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: goldAccent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          leaf.ayetBody,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontFamily: AppTheme.displayFontFamily,
                            color: scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      TextButton(
                        onPressed: onFlipFront,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                        ),
                        child: const Text('← Ön Yüze Dön'),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const BrandLogo(size: 18),
                          const SizedBox(width: 6),
                          Text(
                            'Kıssadan Öğren',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontFamily: AppTheme.displayFontFamily,
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
      ),
    );
  }
}

class _RivetDot extends StatelessWidget {
  const _RivetDot({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.black26, width: 1),
      ),
    );
  }
}

class _PaperCornerCurlPainter extends CustomPainter {
  const _PaperCornerCurlPainter({
    required this.foldColor,
    required this.shadowColor,
  });

  final Color foldColor;
  final Color shadowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Path shadowPath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(0, size.height)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(shadowPath, Paint()..color = shadowColor);

    final Path foldPath = Path()
      ..moveTo(size.width, 6)
      ..lineTo(6, size.height)
      ..lineTo(size.width * 0.42, size.height * 0.42)
      ..close();
    canvas.drawPath(foldPath, Paint()..color = foldColor);
  }

  @override
  bool shouldRepaint(covariant _PaperCornerCurlPainter oldDelegate) {
    return oldDelegate.foldColor != foldColor ||
        oldDelegate.shadowColor != shadowColor;
  }
}

class _SavedLeavesNotebookSheet extends ConsumerWidget {
  const _SavedLeavesNotebookSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SavedCalendarLeavesState state =
        ref.watch(savedCalendarLeavesProvider);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      builder: (BuildContext context, ScrollController controller) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.collections_bookmark_rounded,
                      color: scheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Saklanan Yapraklar',
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Kapat',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (state.leaves.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 36),
                  child: Text(
                    'Henüz saklanmış takvim yaprağı yok. Beğendiğiniz yaprakları "Sakla" butonuyla bu deftere ekleyebilirsiniz.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.separated(
                    controller: controller,
                    itemCount: state.leaves.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (BuildContext context, int index) {
                      final SavedCalendarLeaf leaf = state.leaves[index];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${leaf.gregorianLabel} • ${leaf.hijriLabel}',
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(color: scheme.primary),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Kaldır',
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => ref
                                        .read(
                                          savedCalendarLeavesProvider.notifier,
                                        )
                                        .removeLeaf(leaf.dateKey),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 19,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                leaf.quoteBody,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontFamily: AppTheme.displayFontFamily,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                leaf.kissaTitle,
                                style: theme.textTheme.titleSmall,
                              ),
                              Text(
                                leaf.kissaBody,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
