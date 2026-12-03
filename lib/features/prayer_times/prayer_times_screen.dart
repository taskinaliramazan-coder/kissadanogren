import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/turkey_cities.dart';
import '../../core/location/city_picker_sheet.dart';
import '../../core/sharing/share_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/time/clock_provider.dart';
import '../daily_content/content_models.dart';
import '../daily_content/daily_content_provider.dart';
import '../prayers_duas/duas_and_adhan_screen.dart';
import '../qada/qada_tracker_screen.dart';
import '../religious_days/religious_days_screen.dart';
import 'prayer_times_models.dart';
import 'prayer_times_provider.dart';

/// Vakte göre zarif Türkçe selamlama ve kısa dua/dilek döndürür.
({String greeting, String wish}) buildTimeGreeting(DateTime now) {
  final int hour = now.hour;
  if (hour >= 4 && hour < 11) {
    return (
      greeting: 'Hayırlı Sabahlar',
      wish: 'Gününüz bereketle, kalbiniz inşirahla açılsın.',
    );
  }
  if (hour >= 11 && hour < 15) {
    return (
      greeting: 'Hayırlı Günler',
      wish: 'İşlerinize kolaylık, gönlünüze ferahlık dolsun.',
    );
  }
  if (hour >= 15 && hour < 18) {
    return (
      greeting: 'Hayırlı İkindiler',
      wish: 'Gününüz hayırla ve huzurla tamamlansın.',
    );
  }
  if (hour >= 18 && hour < 22) {
    return (
      greeting: 'Hayırlı Akşamlar',
      wish: 'Hanenize sükûnet, sofranıza bereket dolsun.',
    );
  }
  return (
    greeting: 'Hayırlı Geceler',
    wish: 'Geceniz rahmet, esenlik ve huzurla dolsun.',
  );
}

/// Ana Ekran (Namaz Vakitleri & Günlük Manevi Akış):
/// - Vakte göre selamlama/dilek ve İslami geometrik desenli arka fonlu geri sayım kartı
/// - Kompakt şehir seçici (girişte seçilen il doğrudan gelir)
/// - Yatay (yana doğru) sıralı 6 namaz vakti şeridi
/// - Dualar & Ezan, Kaza Namazları ve Dini Günler hızlı araçları
/// - Günün Ayeti ve Günün Hadisi özet kartları
/// - Açılır 30 günlük çevrimdışı imsakiye
class PrayerTimesScreen extends ConsumerStatefulWidget {
  const PrayerTimesScreen({super.key});

  @override
  ConsumerState<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends ConsumerState<PrayerTimesScreen> {
  late final ValueNotifier<DateTime> _nowNotifier;
  Timer? _countdownTimer;
  bool _showMonthlyPreview = false;

  @override
  void initState() {
    super.initState();
    _nowNotifier = ValueNotifier<DateTime>(ref.read(clockProvider)());
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      _nowNotifier.value = ref.read(clockProvider)();
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _nowNotifier.dispose();
    super.dispose();
  }

  Future<void> _openCityPicker(TurkeyCity currentCity) async {
    final TurkeyCity? picked = await showModalBottomSheet<TurkeyCity>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext sheetContext) {
        return TurkeyCityPickerSheet(
          selectedCity: currentCity,
          searchFieldKey: const ValueKey<String>('prayer_city_search_field'),
          itemKeyPrefix: 'prayer_city_item_',
        );
      },
    );
    if (picked != null && mounted) {
      await ref.read(prayerTimesControllerProvider.notifier).selectCity(picked);
    }
  }

  Future<void> _copyDailyItem(DailyContentItem item) async {
    await ref.read(contentShareServiceProvider).copyText(item.formattedShareText);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('İçerik panoya kopyalandı')));
  }

  Future<void> _shareDailyItem(DailyContentItem item) async {
    await ref.read(contentShareServiceProvider).shareText(
          text: item.formattedShareText,
          subject: '${item.type.label} — ${item.title}',
        );
  }

  @override
  Widget build(BuildContext context) {
    final PrayerTimesState state = ref.watch(prayerTimesControllerProvider);
    final DailyContentState dailyState =
        ref.watch(dailyContentControllerProvider);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final DateTime now = ref.read(clockProvider)();

    final List<DailyContentItem> todayDaily =
        dailyState.bundle?.todayItems ?? const <DailyContentItem>[];
    final DailyContentItem? todayAyet = todayDaily
        .where((DailyContentItem i) => i.type == DailyContentType.ayet)
        .firstOrNull;
    final DailyContentItem? todayHadis = todayDaily
        .where((DailyContentItem i) => i.type == DailyContentType.hadis)
        .firstOrNull;

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(prayerTimesControllerProvider.notifier).refresh();
        await ref.read(dailyContentControllerProvider.notifier).refresh();
      },
      child: ListView(
        key: const ValueKey<String>('home_scroll_list'),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          // Üst kompakt konum & tarih satırı
          _CompactTopLocationRow(
            city: state.city,
            today: state.bundle?.today,
            now: now,
            isLoading: state.isLoading,
            onTapCity: () => _openCityPicker(state.city),
            onRefresh: () =>
                ref.read(prayerTimesControllerProvider.notifier).refresh(),
          ),
          const SizedBox(height: 12),

          if (state.isLoading && state.bundle == null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: 32,
                      color: scheme.primary,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${state.city.name} için namaz vakitleri hazırlanıyor...',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            )
          else if (state.bundle == null)
            _PrayerErrorCard(
              message: state.errorMessage ??
                  'Namaz vakitleri henüz yüklenmedi.',
              onRetry: () =>
                  ref.read(prayerTimesControllerProvider.notifier).refresh(),
              onPickCity: () => _openCityPicker(state.city),
            )
          else ...[
            ValueListenableBuilder<DateTime>(
              valueListenable: _nowNotifier,
              builder: (BuildContext context, DateTime currentTime, _) {
                final NextPrayerInfo nextInfo = calculateNextPrayerInfo(
                  today: state.bundle!.today,
                  now: currentTime,
                  tomorrow: state.bundle!.tomorrow,
                );
                final ({String greeting, String wish}) greetingData =
                    buildTimeGreeting(currentTime);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _PatternCountdownHeroCard(
                      key: const ValueKey<String>('prayer_countdown_card'),
                      info: nextInfo,
                      cityName: state.city.name,
                      greeting: greetingData.greeting,
                      wish: greetingData.wish,
                      hijriDate: state.bundle!.today.hijriDate,
                    ),
                    const SizedBox(height: 14),
                    _HorizontalPrayerStrip(
                      today: state.bundle!.today,
                      currentPrayer: nextInfo.currentPrayer,
                      nextPrayer: nextInfo.nextPrayer,
                    ),
                  ],
                );
              },
            ),
            if (state.bundle!.statusMessage != null &&
                state.bundle!.isOfflineFallback) ...[
              const SizedBox(height: 10),
              _StatusBanner(
                message: state.bundle!.statusMessage!,
                isOffline: true,
              ),
            ],
          ],

          const SizedBox(height: 16),

          // Manevi Araçlar: Dualar & Ezan, Kaza Namazları, Dini Günler
          _HomeQuickModulesRow(
            onOpenDuas: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const DuasAndAdhanScreen(),
              ),
            ),
            onOpenQada: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const QadaTrackerScreen(),
              ),
            ),
            onOpenReligiousDays: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ReligiousDaysScreen(),
              ),
            ),
          ),

          // Ana Ekranda Günün Ayeti ve Günün Hadisi
          if (todayAyet != null) ...[
            const SizedBox(height: 16),
            _HomeDailySpotlightCard(
              key: const ValueKey<String>('home_today_ayet_card'),
              item: todayAyet,
              onCopy: () => _copyDailyItem(todayAyet),
              onShare: () => _shareDailyItem(todayAyet),
            ),
          ],
          if (todayHadis != null) ...[
            const SizedBox(height: 12),
            _HomeDailySpotlightCard(
              key: const ValueKey<String>('home_today_hadis_card'),
              item: todayHadis,
              onCopy: () => _copyDailyItem(todayHadis),
              onShare: () => _shareDailyItem(todayHadis),
            ),
          ],

          // 30 Günlük Çevrimdışı İmsakiye
          if (state.bundle != null &&
              state.bundle!.upcomingDays.length > 1) ...[
            const SizedBox(height: 14),
            _MonthlyCacheCard(
              days: state.bundle!.upcomingDays,
              expanded: _showMonthlyPreview,
              onToggle: () {
                setState(() {
                  _showMonthlyPreview = !_showMonthlyPreview;
                });
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _CompactTopLocationRow extends StatelessWidget {
  const _CompactTopLocationRow({
    required this.city,
    required this.today,
    required this.now,
    required this.isLoading,
    required this.onTapCity,
    required this.onRefresh,
  });

  final TurkeyCity city;
  final DailyPrayerTimes? today;
  final DateTime now;
  final bool isLoading;
  final VoidCallback onTapCity;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final DateTime displayDate =
        today != null ? parseDateKey(today!.dateKey) : now;

    return Row(
      children: [
        Flexible(
          child: InkWell(
            key: const ValueKey<String>('prayer_city_selector_button'),
            onTap: onTapCity,
            borderRadius: BorderRadius.circular(99),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: scheme.outline),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      '${city.name}, Türkiye',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: scheme.primary,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            formatShortTurkishDate(displayDate),
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium,
          ),
        ),
        IconButton(
          key: const ValueKey<String>('prayer_refresh_button'),
          tooltip: 'Vakitleri Yenile',
          visualDensity: VisualDensity.compact,
          onPressed: isLoading ? null : onRefresh,
          icon: Icon(
            isLoading ? Icons.sync_rounded : Icons.refresh_rounded,
            size: 19,
          ),
        ),
      ],
    );
  }
}

/// İslami geometrik yıldız & kemer filigranlı, vakte uygun dilekli geri sayım kartı.
class _PatternCountdownHeroCard extends StatelessWidget {
  const _PatternCountdownHeroCard({
    super.key,
    required this.info,
    required this.cityName,
    required this.greeting,
    required this.wish,
    required this.hijriDate,
  });

  final NextPrayerInfo info;
  final String cityName;
  final String greeting;
  final String wish;
  final String hijriDate;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color bgStart = isDark ? const Color(0xFF1A2924) : AppColors.deepSage;
    final Color bgEnd =
        isDark ? const Color(0xFF13201C) : const Color(0xFF1E4337);
    final Color fg = AppColors.lightCream;
    final Color mutedFg = AppColors.sandCream.withValues(alpha: 0.86);
    final Color accent = AppColors.mintGreen;

    final String nextHour =
        '${info.nextPrayerDateTime.hour.toString().padLeft(2, '0')}:'
        '${info.nextPrayerDateTime.minute.toString().padLeft(2, '0')}';

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[bgStart, bgEnd],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.sage,
          ),
        ),
        child: CustomPaint(
          painter: _IslamicPatternPainter(
            color: accent.withValues(alpha: isDark ? 0.10 : 0.14),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            greeting,
                            key: const ValueKey<String>('home_greeting_text'),
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: fg,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            wish,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: mutedFg,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        nextHour,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: fg,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  info.isTomorrow
                      ? 'Yarının ${info.nextPrayer.turkishLabel} Vaktine'
                      : 'Sıradaki Vakit • ${info.nextPrayer.turkishLabel}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    info.formattedRemaining,
                    key: const ValueKey<String>('prayer_countdown_text'),
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontFamily: AppTheme.bodyFontFamily,
                      color: fg,
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  hijriDate.isNotEmpty
                      ? '${info.currentPrayer.turkishLabel} vakti • $hijriDate'
                      : 'Mevcut vakit: ${info.currentPrayer.turkishLabel} • $cityName',
                  style: theme.textTheme.labelMedium?.copyWith(color: mutedFg),
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: info.intervalProgress,
                    minHeight: 6,
                    backgroundColor: fg.withValues(alpha: 0.16),
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// İnce, zarif 8 köşeli İslami yıldız ve kemer filigran deseni.
class _IslamicPatternPainter extends CustomPainter {
  const _IslamicPatternPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    // Sağ üstte zarif 8 köşeli geometrik yıldız motifi
    final Offset starCenter = Offset(size.width - 34, 42);
    _drawEightPointStar(canvas, starCenter, 58, stroke);
    _drawEightPointStar(canvas, starCenter, 34, stroke);
    canvas.drawCircle(starCenter, 72, stroke);

    // Sol altta yumuşak kemer arkı
    final Path arch = Path()
      ..addArc(
        Rect.fromCircle(
          center: Offset(28, size.height + 24),
          radius: 92,
        ),
        -math.pi,
        math.pi,
      );
    canvas.drawPath(arch, stroke);
  }

  void _drawEightPointStar(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint,
  ) {
    for (int rot = 0; rot < 2; rot++) {
      final double offsetAngle = rot * (math.pi / 4);
      final Path square = Path();
      for (int i = 0; i < 4; i++) {
        final double angle = offsetAngle + (i * math.pi / 2);
        final Offset pt = Offset(
          center.dx + math.cos(angle) * radius,
          center.dy + math.sin(angle) * radius,
        );
        if (i == 0) {
          square.moveTo(pt.dx, pt.dy);
        } else {
          square.lineTo(pt.dx, pt.dy);
        }
      }
      square.close();
      canvas.drawPath(square, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _IslamicPatternPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// İmsak → Yatsı yana doğru (yatay) sıralı minimal namaz vakti şeridi.
class _HorizontalPrayerStrip extends StatelessWidget {
  const _HorizontalPrayerStrip({
    required this.today,
    required this.currentPrayer,
    required this.nextPrayer,
  });

  final DailyPrayerTimes today;
  final PrayerName currentPrayer;
  final PrayerName nextPrayer;

  IconData _iconFor(PrayerName prayer) {
    return switch (prayer) {
      PrayerName.fajr => Icons.nights_stay_outlined,
      PrayerName.sunrise => Icons.wb_twilight_rounded,
      PrayerName.dhuhr => Icons.wb_sunny_outlined,
      PrayerName.asr => Icons.wb_sunny_rounded,
      PrayerName.maghrib => Icons.sunny_snowing,
      PrayerName.isha => Icons.dark_mode_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return SingleChildScrollView(
      key: const ValueKey<String>('horizontal_prayer_strip'),
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < PrayerName.values.length; i++) ...[
            Builder(
              builder: (BuildContext context) {
                final PrayerName prayer = PrayerName.values[i];
                final bool isNext = prayer == nextPrayer;
                final bool isCurrent = prayer == currentPrayer;
                return Container(
                  key: ValueKey<String>('prayer_row_${prayer.name}'),
                  width: 82,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isNext
                        ? scheme.primary
                        : (isCurrent
                            ? AppColors.mintGreen.withValues(alpha: 0.20)
                            : scheme.surfaceContainerLow),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isNext
                          ? scheme.primary
                          : (isCurrent
                              ? AppColors.sage.withValues(alpha: 0.6)
                              : scheme.outline),
                      width: isNext ? 1.4 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _iconFor(prayer),
                        size: 18,
                        color: isNext ? scheme.onPrimary : scheme.primary,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        prayer.turkishLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: isNext
                              ? scheme.onPrimary.withValues(alpha: 0.92)
                              : scheme.onSurfaceVariant,
                          fontWeight:
                              isNext || isCurrent ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          today.timeFor(prayer),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: isNext ? scheme.onPrimary : scheme.onSurface,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            if (i < PrayerName.values.length - 1) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

class _HomeQuickModulesRow extends StatelessWidget {
  const _HomeQuickModulesRow({
    required this.onOpenDuas,
    required this.onOpenQada,
    required this.onOpenReligiousDays,
  });

  final VoidCallback onOpenDuas;
  final VoidCallback onOpenQada;
  final VoidCallback onOpenReligiousDays;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _QuickModuleTile(
            key: const ValueKey<String>('home_module_duas'),
            icon: Icons.volunteer_activism_outlined,
            title: 'Dualar & Ezan',
            onTap: onOpenDuas,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickModuleTile(
            key: const ValueKey<String>('home_module_qada'),
            icon: Icons.event_repeat_rounded,
            title: 'Kaza Namazı',
            onTap: onOpenQada,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickModuleTile(
            key: const ValueKey<String>('home_module_religious_days'),
            icon: Icons.nights_stay_outlined,
            title: 'Dini Günler',
            onTap: onOpenReligiousDays,
          ),
        ),
      ],
    );
  }
}

class _QuickModuleTile extends StatelessWidget {
  const _QuickModuleTile({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.mintGreen.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: scheme.primary),
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  title,
                  maxLines: 1,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w600,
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

class _HomeDailySpotlightCard extends StatelessWidget {
  const _HomeDailySpotlightCard({
    super.key,
    required this.item,
    required this.onCopy,
    required this.onShare,
  });

  final DailyContentItem item;
  final VoidCallback onCopy;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(item.type.icon, size: 18, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.type.label,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Kopyala',
                  visualDensity: VisualDensity.compact,
                  onPressed: onCopy,
                  icon: const Icon(Icons.copy_rounded, size: 18),
                ),
                IconButton(
                  tooltip: 'Paylaş',
                  visualDensity: VisualDensity.compact,
                  onPressed: onShare,
                  icon: const Icon(Icons.share_outlined, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              item.title,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              item.body,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Text(
              item.sourceRef,
              style: theme.textTheme.labelMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.message,
    required this.isOffline,
  });

  final String message;
  final bool isOffline;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outline),
      ),
      child: Row(
        children: [
          Icon(
            isOffline ? Icons.cloud_off_rounded : Icons.verified_outlined,
            size: 18,
            color: scheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyCacheCard extends StatelessWidget {
  const _MonthlyCacheCard({
    required this.days,
    required this.expanded,
    required this.onToggle,
  });

  final List<DailyPrayerTimes> days;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Card(
      child: Column(
        children: [
          ListTile(
            key: const ValueKey<String>('prayer_monthly_toggle'),
            leading: Icon(Icons.calendar_month_rounded, color: scheme.primary),
            title: Text(
              '30 Günlük İmsakiye (${days.length} gün)',
              style: theme.textTheme.titleSmall,
            ),
            subtitle: Text(
              'Çevrimdışı yerel takvim',
              style: theme.textTheme.labelMedium,
            ),
            trailing: Icon(
              expanded
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
            ),
            onTap: onToggle,
          ),
          if (expanded) ...[
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Text('Tarih', style: theme.textTheme.labelMedium),
                        ),
                        for (final String col in const <String>[
                          'İmsak',
                          'Öğle',
                          'İkindi',
                          'Akşam',
                          'Yatsı',
                        ])
                          Expanded(
                            child: Text(
                              col,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.labelSmall,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const Divider(),
                  for (final DailyPrayerTimes day in days.take(30))
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 7,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              formatShortTurkishDate(parseDateKey(day.dateKey)),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                          for (final String t in <String>[
                            day.fajr,
                            day.dhuhr,
                            day.asr,
                            day.maghrib,
                            day.isha,
                          ])
                            Expanded(
                              child: Text(
                                t,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurface,
                                  fontFeatures: const <FontFeature>[
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PrayerErrorCard extends StatelessWidget {
  const _PrayerErrorCard({
    required this.message,
    required this.onRetry,
    required this.onPickCity,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onPickCity;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            Icon(Icons.cloud_off_rounded, size: 40, color: scheme.primary),
            const SizedBox(height: 12),
            Text(
              'Çevrimdışı Durum',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Tekrar Dene'),
                ),
                OutlinedButton.icon(
                  onPressed: onPickCity,
                  icon: const Icon(Icons.location_city_rounded),
                  label: const Text('Manuel Şehir Seç'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
