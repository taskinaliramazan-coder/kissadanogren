import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/turkey_cities.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/location/city_picker_sheet.dart';
import '../../core/services/home_widget_service.dart';
import '../../core/services/prayer_service.dart';
import '../../core/services/remote_sync_service.dart';
import '../../core/sharing/share_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/vakit_atmosphere.dart';
import '../../core/time/clock_provider.dart';
import '../../core/widgets/pattern_painters.dart';
import '../../core/widgets/share_card_studio.dart';
import '../favorites/favorites_provider.dart';
import '../prayer_times/prayer_times_models.dart';
import '../prayer_times/prayer_times_provider.dart';
import '../qada/qada_tracker_screen.dart';
import '../tools/goodness_garden_screen.dart';
import 'goodness_garden_provider.dart';

/// Görsel açıdan zenginleştirilmiş, vakte duyarlı gökyüzü yaylı Vakit Ana Ekranı:
/// - Blok 1: Gökyüzü Güneş/Hilal Yaylı, Işıltılı 6 Vakitli Atmosferik Hero Kartı
/// - Blok 2: Her biri özgün mücevher-pastel tonda 4 Hızlı Kısayol + Hızlı Vakit/Kıble Şeridi
/// - Blok 3: Renk Kodlu 4 Sekmeli Manevi Deste (Ayet · Hadis · Dua · İnovatif İyilik Çiçeği)
/// - Bağlamsal Cuma Modu & Gece Rutini
class HomeVakitScreen extends ConsumerStatefulWidget {
  const HomeVakitScreen({
    super.key,
    required this.onOpenKissa,
    required this.onOpenQuran,
    required this.onOpenTasbih,
    this.onOpenAlarm,
    this.onOpenQibla,
  });

  final VoidCallback onOpenKissa;
  final VoidCallback onOpenQuran;
  final VoidCallback onOpenTasbih;
  final VoidCallback? onOpenAlarm;
  final VoidCallback? onOpenQibla;

  @override
  ConsumerState<HomeVakitScreen> createState() => _HomeVakitScreenState();
}

class _HomeVakitScreenState extends ConsumerState<HomeVakitScreen> {
  late final ValueNotifier<DateTime> _nowNotifier;
  Timer? _timer;
  int _deckIndex = 0; // 0: Ayet, 1: Hadis, 2: Dua, 3: İyilik Çiçeği
  Map<String, dynamic> _dailyFeed = const <String, dynamic>{};
  String _lastWidgetSyncKey = '';

  @override
  void initState() {
    super.initState();
    _nowNotifier = ValueNotifier<DateTime>(ref.read(clockProvider)());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) _nowNotifier.value = ref.read(clockProvider)();
    });
    Future<void>.microtask(_loadFeed);
  }

  Future<void> _loadFeed() async {
    try {
      final Map<String, dynamic> loaded = await ref
          .read(remoteSyncServiceProvider)
          .loadModuleJson(RemoteModuleKey.dailyFeed);
      if (mounted && loaded.isNotEmpty) {
        setState(() => _dailyFeed = loaded);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    _nowNotifier.dispose();
    super.dispose();
  }

  Future<void> _openCityPicker(TurkeyCity current) async {
    final TurkeyCity? picked = await showModalBottomSheet<TurkeyCity>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => TurkeyCityPickerSheet(
        selectedCity: current,
        searchFieldKey: const ValueKey<String>('vakit_city_search'),
        itemKeyPrefix: 'vakit_city_',
      ),
    );
    if (picked != null && mounted) {
      await ref.read(prayerTimesControllerProvider.notifier).selectCity(picked);
    }
  }

  void _openQadaSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const SizedBox(
        height: 560,
        child: QadaTrackerScreen(),
      ),
    );
  }

  void _openMonthlySheet(List<DailyPrayerTimes> days, String cityName) {
    final ThemeData theme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext ctx) {
        return SizedBox(
          height: 540,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 10, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$cityName • 30 Günlük Aylık Vakit',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(14),
                  itemCount: days.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, int i) {
                    final DailyPrayerTimes d = days[i];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 78,
                            child: Text(
                              d.dateKey.substring(5),
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontFeatures: AppTheme.tabularFigures,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              '${d.fajr}  ${d.sunrise}  ${d.dhuhr}  ${d.asr}  ${d.maghrib}  ${d.isha}',
                              textAlign: TextAlign.end,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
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
      },
    );
  }

  void _openSukunetMode(
    DailyPrayerTimes today,
    NextPrayerInfo nextInfo,
    String cityName,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _SukunetModeScreen(
          today: today,
          nextInfo: nextInfo,
          cityName: cityName,
        ),
      ),
    );
  }

  void _openNightRoutineSheet() {
    final ThemeData theme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (BuildContext ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Gece Rutini', style: theme.textTheme.headlineSmall),
              const SizedBox(height: 6),
              Text(
                'Yatsı sonrası kalbi dinginleştiren sünnet ve tefekkür adımları:',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const Icon(Icons.menu_book_rounded),
                title: const Text('Mülk Suresi Oku / Dinle'),
                subtitle: const Text('30 ayet • 15/30 dk uyku zamanlayıcılı'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  widget.onOpenQuran();
                },
              ),
              ListTile(
                leading: const Icon(Icons.auto_stories_rounded),
                title: const Text('Günün Kıssasını Oku'),
                subtitle: const Text('Sahih kıssa ve tefekkür notu'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  widget.onOpenKissa();
                },
              ),
              ListTile(
                leading: const Icon(Icons.grain_rounded),
                title: const Text("33'lü Gece Tesbihatı"),
                subtitle: const Text('Sübhanallah · Elhamdülillah · Allahu Ekber'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  widget.onOpenTasbih();
                },
              ),
              const Divider(height: 18),
              Text(
                'بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا',
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: AppTheme.arabicFontFamily,
                  fontSize: 22,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "“Allah'ım! Senin adınla uyur ve Senin adınla uyanırım.” (Sahîh-i Buhârî, Deavât, 7)",
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium,
              ),
            ],
          ),
        );
      },
    );
  }

  Map<String, dynamic> _pickDailyDeckItem(String listKey, DateTime now) {
    final Object? listObj = _dailyFeed[listKey];
    if (listObj is List && listObj.isNotEmpty) {
      final int dayOfYear =
          now.difference(DateTime(now.year, 1, 1)).inDays.abs();
      final Object? item = listObj[dayOfYear % listObj.length];
      if (item is Map<String, dynamic>) return item;
    }
    return switch (listKey) {
      'ayetler' => const <String, dynamic>{
          'id': 'fallback_ayet',
          'arabic': 'فَإِنَّ مَعَ الْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ الْعُسْرِ يُسْرًا',
          'title': 'Güçlükle Beraber Kolaylık',
          'body': <String, String>{
            'tr': 'Elbette güçlükle beraber şüphesiz bir kolaylık vardır.',
          },
          'source_ref': 'İnşirah Suresi, 94:5-6 (Diyanet Meali)',
        },
      'hadisler' => const <String, dynamic>{
          'id': 'fallback_hadis',
          'arabic': 'إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ',
          'title': 'Ameller Niyetlere Göredir',
          'body': <String, String>{
            'tr':
                'Ameller ancak niyetlere göredir ve herkes için yalnızca niyet ettiği şey vardır.',
          },
          'source_ref': "Sahîh-i Buhârî, Bed'ü'l-Vahy, 1",
        },
      _ => const <String, dynamic>{
          'id': 'fallback_dua',
          'arabic':
              'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
          'title': 'Dünya ve Ahiret İyiliği Duası',
          'body': <String, String>{
            'tr':
                'Rabbimiz! Bize dünyada da iyilik ver, ahirette de iyilik ver ve bizi ateş azabından koru.',
          },
          'source_ref': 'Bakara Suresi, 2:201',
        },
    };
  }

  double _computePrayerArcProgress({
    required DateTime now,
    required DailyPrayerTimes today,
    required NextPrayerInfo nextInfo,
  }) {
    final DateTime start = today.dateTimeFor(nextInfo.currentPrayer);
    DateTime end = today.dateTimeFor(nextInfo.nextPrayer);
    if (!end.isAfter(start)) {
      end = end.add(const Duration(days: 1));
    }
    DateTime current = now;
    if (current.isBefore(start)) {
      current = current.add(const Duration(days: 1));
    }
    final int totalSeconds = math.max(1, end.difference(start).inSeconds);
    final int elapsedSeconds = current.difference(start).inSeconds;
    return (elapsedSeconds / totalSeconds).clamp(0.05, 0.96);
  }

  IconData _prayerIcon(PrayerName p) => switch (p) {
        PrayerName.fajr => Icons.nights_stay_outlined,
        PrayerName.sunrise => Icons.wb_twilight_rounded,
        PrayerName.dhuhr => Icons.wb_sunny_outlined,
        PrayerName.asr => Icons.sunny_snowing,
        PrayerName.maghrib => Icons.wb_twilight_outlined,
        PrayerName.isha => Icons.bedtime_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final PrayerTimesState prayerState =
        ref.watch(prayerTimesControllerProvider);
    final GoodnessGardenState garden = ref.watch(goodnessGardenProvider);
    final AppLanguage lang = ref.watch(appLanguageProvider);
    final AppL10n l10n = AppL10n(lang);
    final int hijriOffset = ref.watch(hijriOffsetDaysProvider);
    final RemoteAppConfig? remoteConfig =
        ref.watch(remoteConfigProvider).asData?.value;
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;

    return ValueListenableBuilder<DateTime>(
      valueListenable: _nowNotifier,
      builder: (BuildContext context, DateTime now, _) {
        final List<DailyPrayerTimes> upcoming =
            prayerState.bundle?.upcomingDays.isNotEmpty == true
                ? prayerState.bundle!.upcomingDays
                : OfflinePrayerService.calculateRange(
                    cityName: prayerState.city.name,
                    latitude: prayerState.city.latitude,
                    longitude: prayerState.city.longitude,
                    startDate: now,
                    hijriOffsetDays: hijriOffset,
                  );
        final DailyPrayerTimes today = upcoming.first;
        final DailyPrayerTimes? tomorrow =
            upcoming.length > 1 ? upcoming[1] : null;
        final NextPrayerInfo nextInfo = calculateNextPrayerInfo(
          today: today,
          now: now,
          tomorrow: tomorrow,
        );
        final HijriDateParts hijri = OfflinePrayerService.gregorianToHijri(
          now,
          offsetDays: hijriOffset,
        );
        final String widgetSyncKey =
            '${prayerState.city.name}|${nextInfo.nextPrayer.name}|${today.timeFor(nextInfo.nextPrayer)}|${hijri.day}';
        if (_lastWidgetSyncKey != widgetSyncKey) {
          _lastWidgetSyncKey = widgetSyncKey;
          HomeWidgetService.updatePrayerWidget(
            cityName: prayerState.city.name,
            nextPrayerName: nextInfo.nextPrayer.turkishLabel,
            nextPrayerTime: today.timeFor(nextInfo.nextPrayer),
            hijriDate: hijri.formattedTurkish(),
          );
        }
        final bool isRamadan =
            hijri.isRamadan || (remoteConfig?.ramadanModeOverride ?? false);
        final bool isFriday = now.weekday == DateTime.friday;
        final bool isNightRoutineTime = now.hour >= 20 || now.hour < 4;

        final VakitAtmosphere atmosphere = VakitAtmosphere.forPrayer(
          prayer: nextInfo.currentPrayer,
          brightness: brightness,
        );
        final double arcProgress = _computePrayerArcProgress(
          now: now,
          today: today,
          nextInfo: nextInfo,
        );
        final bool isNightOrb = nextInfo.currentPrayer == PrayerName.isha ||
            nextInfo.currentPrayer == PrayerName.fajr;

        final ({String label, String countdown}) heroCountdown = _buildCountdown(
          now: now,
          today: today,
          tomorrow: tomorrow,
          nextInfo: nextInfo,
          isRamadan: isRamadan,
          l10n: l10n,
        );

        final String todayKey = formatDateKey(now);
        final bool doneCharityToday = garden.isCompletedOn(todayKey);

        final List<ModuleAccent> deckAccents = const <ModuleAccent>[
          AppColors.accentQuran,
          AppColors.accentKissa,
          AppColors.accentDays,
          AppColors.accentBlossom,
        ];
        final ModuleAccent activeDeckAccent = deckAccents[_deckIndex];
        final Color activeDeckFg = activeDeckAccent.foreground(brightness);

        return SingleChildScrollView(
          key: const ValueKey<String>('home_vakit_screen'),
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── BLOK 1: Gökyüzü Yaylı & Zenginleştirilmiş Vakit Hero Kartı ──
              Container(
                key: const ValueKey<String>('vakit_hero_card'),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: atmosphere.gradientColors,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: atmosphere.accentColor.withValues(alpha: 0.42),
                    width: 1.1,
                  ),
                  boxShadow: AppShadows.softCard(brightness),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(21),
                  child: Stack(
                    children: [
                      // Selçuklu köşe girih deseni
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: CornerGirihPainter(
                              color: atmosphere.accentColor,
                              opacity: 0.10,
                              showBottomLeft: true,
                            ),
                          ),
                        ),
                      ),
                      // Yumuşak atmosferik ışık küresi (sağ üst)
                      Positioned(
                        top: -36,
                        right: -28,
                        child: IgnorePointer(
                          child: Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: <Color>[
                                  atmosphere.accentColor.withValues(alpha: 0.24),
                                  atmosphere.accentColor.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(13, 10, 13, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Üst satır: Şehir hapı + Hicri tarih + Sükûnet Modu (1.30x dar ekranda taşmasız)
                            Row(
                              children: [
                                Flexible(
                                  flex: 3,
                                  child: InkWell(
                                    key: const ValueKey<String>(
                                        'vakit_city_button'),
                                    onTap: () =>
                                        _openCityPicker(prayerState.city),
                                    borderRadius: BorderRadius.circular(99),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: atmosphere.foregroundColor
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.location_on_rounded,
                                            size: 13,
                                            color: atmosphere.accentColor,
                                          ),
                                          const SizedBox(width: 3),
                                          Flexible(
                                            child: Text(
                                              prayerState.city.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color:
                                                    atmosphere.foregroundColor,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  flex: 4,
                                  child: Text(
                                    hijri.formattedTurkish(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: atmosphere.accentColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  flex: 3,
                                  child: InkWell(
                                    key: const ValueKey<String>(
                                        'vakit_sukunet_button'),
                                    onTap: () => _openSukunetMode(
                                      today,
                                      nextInfo,
                                      prayerState.city.name,
                                    ),
                                    borderRadius: BorderRadius.circular(99),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: atmosphere.foregroundColor
                                            .withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(99),
                                        border: Border.all(
                                          color: atmosphere.accentColor
                                              .withValues(alpha: 0.55),
                                          width: 0.9,
                                        ),
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          l10n.t('sukunetMode'),
                                          maxLines: 1,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: atmosphere.foregroundColor,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            // Orta blok: Geri sayım + Gökyüzü Güneş/Hilal İlerleme Yayı
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: atmosphere.accentColor
                                              .withValues(alpha: 0.18),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '${atmosphere.label} • ${today.timeFor(nextInfo.nextPrayer)}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: atmosphere.accentColor,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        heroCountdown.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                          color:
                                              atmosphere.mutedForegroundColor,
                                        ),
                                      ),
                                      const SizedBox(height: 1),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          heroCountdown.countdown,
                                          key: const ValueKey<String>(
                                              'vakit_hero_countdown'),
                                          style: theme.textTheme.displaySmall
                                              ?.copyWith(
                                            fontFamily: AppTheme.bodyFontFamily,
                                            fontSize: 30,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.6,
                                            color: atmosphere.foregroundColor,
                                            fontFeatures:
                                                AppTheme.tabularFigures,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                // Canlı Güneş / Hilal Gökyüzü Yayı
                                SizedBox(
                                  width: 86,
                                  height: 54,
                                  child: CustomPaint(
                                    painter: _CelestialArcPainter(
                                      progress: arcProgress,
                                      arcColor: atmosphere.accentColor,
                                      trackColor: atmosphere.foregroundColor
                                          .withValues(alpha: 0.24),
                                      isNight: isNightOrb,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            // Alt şerit: İkonlu 6 vakit cam şeridi
                            Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  for (final PrayerName p
                                      in PrayerName.values) ...[
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 6,
                                          horizontal: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: p == nextInfo.nextPrayer
                                              ? atmosphere.accentColor
                                                  .withValues(alpha: 0.26)
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: p == nextInfo.nextPrayer
                                              ? Border.all(
                                                  color: atmosphere.accentColor,
                                                  width: 1,
                                                )
                                              : null,
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              _prayerIcon(p),
                                              size: 13,
                                              color: p == nextInfo.nextPrayer
                                                  ? atmosphere.accentColor
                                                  : atmosphere
                                                      .mutedForegroundColor
                                                      .withValues(alpha: 0.78),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              p.turkishLabel,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                fontSize: 9.5,
                                                color: p == nextInfo.nextPrayer
                                                    ? atmosphere.accentColor
                                                    : atmosphere
                                                        .mutedForegroundColor,
                                              ),
                                            ),
                                            const SizedBox(height: 1),
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                today.timeFor(p),
                                                style: theme
                                                    .textTheme.labelSmall
                                                    ?.copyWith(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: atmosphere
                                                      .foregroundColor,
                                                  fontFeatures:
                                                      AppTheme.tabularFigures,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    if (p != PrayerName.isha)
                                      const SizedBox(width: 2),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // ── BAĞLAMSAL CUMA MODU (yalnızca Cuma günü görünür) ──
              if (isFriday) ...[
                Container(
                  key: const ValueKey<String>('vakit_friday_mode_strip'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accentTasbih.tint(brightness),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.accentTasbih
                          .foreground(brightness)
                          .withValues(alpha: 0.42),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.mosque_rounded,
                        size: 18,
                        color: AppColors.accentTasbih.foreground(brightness),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Cuma Modu • Salavat: ${garden.fridaySalawatDate == todayKey ? garden.fridaySalawatCount : 0}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: widget.onOpenQuran,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                        ),
                        child: const Text('Kehf'),
                      ),
                      TextButton(
                        onPressed: () => ref
                            .read(goodnessGardenProvider.notifier)
                            .incrementFridaySalawat(),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                        ),
                        child: const Text('+Salavat'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 7),
              ],

              // ── BLOK 2: Özgün Renkli 4 Hızlı Kısayol ──
              Row(
                key: const ValueKey<String>('vakit_shortcuts_row'),
                children: [
                  Expanded(
                    child: _QuickShortcutChip(
                      key: const ValueKey<String>('shortcut_kissa'),
                      icon: Icons.auto_stories_rounded,
                      label: l10n.t('shortcutKissa'),
                      accent: AppColors.accentKissa,
                      onTap: widget.onOpenKissa,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _QuickShortcutChip(
                      key: const ValueKey<String>('shortcut_quran'),
                      icon: Icons.menu_book_rounded,
                      label: l10n.t('shortcutQuran'),
                      accent: AppColors.accentQuran,
                      onTap: widget.onOpenQuran,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _QuickShortcutChip(
                      key: const ValueKey<String>('shortcut_qada'),
                      icon: Icons.fact_check_rounded,
                      label: l10n.t('shortcutQada'),
                      accent: AppColors.accentDays,
                      onTap: _openQadaSheet,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _QuickShortcutChip(
                      key: const ValueKey<String>('shortcut_monthly'),
                      icon: Icons.calendar_month_rounded,
                      label: l10n.t('shortcutMonthly'),
                      accent: AppColors.accentAlarm,
                      onTap: () =>
                          _openMonthlySheet(upcoming, prayerState.city.name),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // ── BLOK 3: Renk Kodlu 4 Sekmeli Manevi Deste (Ayet · Hadis · Dua · İyilik Çiçeği) ──
              TezhipFrameBox(
                key: const ValueKey<String>('vakit_spiritual_deck'),
                accentColor: activeDeckFg,
                padding: const EdgeInsets.fromLTRB(11, 9, 11, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        for (final (int idx, String label, ModuleAccent acc)
                            in <(int, String, ModuleAccent)>[
                          (0, l10n.t('deckAyet'), AppColors.accentQuran),
                          (1, l10n.t('deckHadis'), AppColors.accentKissa),
                          (2, l10n.t('deckDua'), AppColors.accentDays),
                          (3, l10n.t('deckCharity'), AppColors.accentBlossom),
                        ]) ...[
                          Expanded(
                            child: InkWell(
                              key: ValueKey<String>('deck_tab_$idx'),
                              onTap: () => setState(() => _deckIndex = idx),
                              borderRadius: BorderRadius.circular(11),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 170),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: _deckIndex == idx
                                      ? acc.foreground(brightness)
                                      : acc.tint(brightness).withValues(
                                            alpha: isDark ? 0.55 : 0.75,
                                          ),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Text(
                                  label,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: _deckIndex == idx
                                        ? (isDark
                                            ? AppColors.nightGround
                                            : AppColors.ivoryCard)
                                        : acc.foreground(brightness),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (idx < 3) const SizedBox(width: 5),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_deckIndex < 3)
                      _buildQuoteDeckBody(
                        context: context,
                        item: _pickDailyDeckItem(
                          switch (_deckIndex) {
                            0 => 'ayetler',
                            1 => 'hadisler',
                            _ => 'dualar',
                          },
                          now,
                        ),
                        categoryLabel: switch (_deckIndex) {
                          0 => l10n.t('deckAyet'),
                          1 => l10n.t('deckHadis'),
                          _ => l10n.t('deckDua'),
                        },
                        favType: switch (_deckIndex) {
                          0 => FavoriteItemType.ayet,
                          1 => FavoriteItemType.hadis,
                          _ => FavoriteItemType.soz,
                        },
                        accent: activeDeckAccent,
                        langCode: lang.code,
                      )
                    else
                      _buildGoodnessFlowerTab(
                        context: context,
                        l10n: l10n,
                        garden: garden,
                        doneToday: doneCharityToday,
                      ),
                  ],
                ),
              ),

              // ── BLOK 4: İki Hızlı İbadet Kartı (Ezan Alarmı + Kıble & Camiler) ──
              if (widget.onOpenAlarm != null || widget.onOpenQibla != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (widget.onOpenAlarm != null)
                      Expanded(
                        child: _CompanionMiniCard(
                          icon: Icons.notifications_active_rounded,
                          title: 'Ezan & Hatırlatıcı',
                          subtitle: 'Gerçek ezan seçimi',
                          accent: AppColors.accentAlarm,
                          onTap: widget.onOpenAlarm!,
                        ),
                      ),
                    if (widget.onOpenAlarm != null &&
                        widget.onOpenQibla != null)
                      const SizedBox(width: 8),
                    if (widget.onOpenQibla != null)
                      Expanded(
                        child: _CompanionMiniCard(
                          icon: Icons.explore_rounded,
                          title: 'Kıble & Camiler',
                          subtitle: 'Pusula ve harita',
                          accent: AppColors.accentQibla,
                          onTap: widget.onOpenQibla!,
                        ),
                      ),
                  ],
                ),
              ],

              // ── BAĞLAMSAL GECE RUTİNİ (Yatsı sonrası) ──
              if (isNightRoutineTime) ...[
                const SizedBox(height: 10),
                InkWell(
                  key: const ValueKey<String>('vakit_night_routine_button'),
                  onTap: _openNightRoutineSheet,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accentDays.tint(brightness),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.accentDays
                            .foreground(brightness)
                            .withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.bedtime_rounded,
                          size: 19,
                          color: AppColors.accentDays.foreground(brightness),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${l10n.t('nightRoutine')} • Mülk Suresi, 33\'lü Tesbihat & Uyku Duası',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: AppColors.accentDays.foreground(brightness),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  ({String label, String countdown}) _buildCountdown({
    required DateTime now,
    required DailyPrayerTimes today,
    required DailyPrayerTimes? tomorrow,
    required NextPrayerInfo nextInfo,
    required bool isRamadan,
    required AppL10n l10n,
  }) {
    if (isRamadan) {
      final DateTime maghrib = today.dateTimeFor(PrayerName.maghrib);
      final DateTime fajrToday = today.dateTimeFor(PrayerName.fajr);
      if (now.isBefore(fajrToday)) {
        return (
          label: l10n.t('sahurCountdown'),
          countdown: _fmtDuration(fajrToday.difference(now)),
        );
      }
      if (now.isBefore(maghrib)) {
        return (
          label: l10n.t('iftarCountdown'),
          countdown: _fmtDuration(maghrib.difference(now)),
        );
      }
      final DateTime? fajrTomorrow = tomorrow?.dateTimeFor(PrayerName.fajr);
      if (fajrTomorrow != null) {
        return (
          label: l10n.t('sahurCountdown'),
          countdown: _fmtDuration(fajrTomorrow.difference(now)),
        );
      }
    }
    return (
      label: '${nextInfo.nextPrayer.turkishLabel} • ${l10n.t('nextPrayer')}',
      countdown: nextInfo.formattedRemaining,
    );
  }

  String _fmtDuration(Duration d) {
    final Duration safe = d.isNegative ? Duration.zero : d;
    final int h = safe.inHours;
    final int m = safe.inMinutes.remainder(60);
    final int s = safe.inSeconds.remainder(60);
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Widget _buildQuoteDeckBody({
    required BuildContext context,
    required Map<String, dynamic> item,
    required String categoryLabel,
    required FavoriteItemType favType,
    required ModuleAccent accent,
    required String langCode,
  }) {
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final Color accentFg = accent.foreground(brightness);
    final Color accentTint = accent.tint(brightness);
    final String id = (item['id'] ?? 'deck_item').toString();
    final String arabic = (item['arabic'] ?? '').toString();
    final String title = (item['title'] ?? categoryLabel).toString();
    final String body = RemoteSyncService.pickLocalized(item['body'], langCode);
    final String sourceRef = (item['source_ref'] ?? '').toString();
    final bool isFav =
        ref.watch(favoritesControllerProvider).contains(id, favType);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (arabic.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: accentTint.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Text(
              arabic,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppTheme.arabicFontFamily,
                fontSize: 19.5,
                height: 1.48,
                color: accentFg,
              ),
            ),
          ),
          const SizedBox(height: 5),
        ],
        Text(
          body,
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontFamily: AppTheme.displayFontFamily,
            fontSize: 15.5,
            height: 1.48,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          sourceRef,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(color: accentFg),
        ),
        const SizedBox(height: 6),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            _SmallDeckAction(
              icon: Icons.copy_rounded,
              label: 'Kopyala',
              accentFg: accentFg,
              accentTint: accentTint,
              onTap: () async {
                await ref.read(contentShareServiceProvider).copyText(
                      '$arabic\n$body\n$sourceRef',
                    );
                if (!context.mounted) return;
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(content: Text('Panoya kopyalandı')),
                  );
              },
            ),
            _SmallDeckAction(
              icon: isFav
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_outline_rounded,
              label: isFav ? 'Kayıtlı' : 'Kaydet',
              accentFg: accentFg,
              accentTint: accentTint,
              onTap: () => ref
                  .read(favoritesControllerProvider.notifier)
                  .toggleFavorite(
                    itemId: id,
                    itemType: favType,
                    title: title,
                    body: body,
                    sourceRef: sourceRef,
                  ),
            ),
            _SmallDeckAction(
              key: const ValueKey<String>('deck_open_png_studio'),
              icon: Icons.image_outlined,
              label: 'Kart',
              accentFg: accentFg,
              accentTint: accentTint,
              onTap: () => ShareCardStudioSheet.open(
                context,
                categoryLabel: categoryLabel,
                title: title,
                body: body,
                sourceRef: sourceRef,
                arabicText: arabic,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGoodnessFlowerTab({
    required BuildContext context,
    required AppL10n l10n,
    required GoodnessGardenState garden,
    required bool doneToday,
  }) {
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final Color blossomFg = AppColors.accentBlossom.foreground(brightness);
    final Color blossomTint = AppColors.accentBlossom.tint(brightness);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            GoodnessFlowerWidget(
              stage: garden.currentStage,
              size: 74,
              petalsFilled: garden.petalsInCurrentCycle,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doneToday
                        ? l10n.t('charityDoneToday')
                        : l10n.t('charityQuestion'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontFamily: AppTheme.displayFontFamily,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${garden.currentStage.label} • ${garden.petalsInCurrentCycle}/4 yaprak • ${garden.bloomedFlowersCount} çiçek',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: blossomFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (!doneToday)
                        FilledButton.tonal(
                          key: const ValueKey<String>('charity_confirm_button'),
                          onPressed: () => ref
                              .read(goodnessGardenProvider.notifier)
                              .markTodayDone(note: 'Bugün bir iyilik yaptım'),
                          style: FilledButton.styleFrom(
                            backgroundColor: blossomFg,
                            foregroundColor: AppColors.ivoryCard,
                            minimumSize: const Size(100, 36),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                          ),
                          child: Text(l10n.t('charityConfirm')),
                        ),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const GoodnessGardenScreen(),
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: blossomFg,
                          side: BorderSide(
                            color: blossomFg.withValues(alpha: 0.4),
                          ),
                          minimumSize: const Size(86, 36),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                        ),
                        icon: const Icon(Icons.local_florist_rounded, size: 15),
                        label: const Text('Bahçem'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        if (!doneToday) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: blossomTint.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final String quick in kQuickGoodnessDeeds.take(3))
                  InkWell(
                    onTap: () => ref
                        .read(goodnessGardenProvider.notifier)
                        .markTodayDone(note: quick),
                    borderRadius: BorderRadius.circular(99),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: blossomFg.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Text(
                        '+ $quick',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: blossomFg,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Vakitler arası gökyüzü güneş/hilal ilerleme yayı çizicisi.
class _CelestialArcPainter extends CustomPainter {
  const _CelestialArcPainter({
    required this.progress,
    required this.arcColor,
    required this.trackColor,
    required this.isNight,
  });

  final double progress;
  final Color arcColor;
  final Color trackColor;
  final bool isNight;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double baseY = h * 0.82;
    final double r = math.min(w * 0.42, h * 0.66);
    final Offset center = Offset(w * 0.5, baseY);

    // Ufuk çizgisi
    canvas.drawLine(
      Offset(w * 0.08, baseY),
      Offset(w * 0.92, baseY),
      Paint()
        ..color = trackColor
        ..strokeWidth = 1.0
        ..strokeCap = StrokeCap.round,
    );

    // Arka yay
    final Rect arcRect = Rect.fromCircle(center: center, radius: r);
    canvas.drawArc(
      arcRect,
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    // İlerleyen altın yay
    canvas.drawArc(
      arcRect,
      math.pi,
      math.pi * progress,
      false,
      Paint()
        ..color = arcColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round,
    );

    // Güneş / Hilal konumu
    final double angle = math.pi + math.pi * progress;
    final Offset orb = Offset(
      center.dx + math.cos(angle) * r,
      center.dy + math.sin(angle) * r,
    );

    // Yumuşak hale
    canvas.drawCircle(
      orb,
      11,
      Paint()..color = arcColor.withValues(alpha: 0.25),
    );
    canvas.drawCircle(orb, 6.0, Paint()..color = arcColor);
    if (isNight) {
      canvas.drawCircle(
        Offset(orb.dx + 2.4, orb.dy - 1.2),
        4.6,
        Paint()..color = const Color(0xFF163C40),
      );
    } else {
      canvas.drawCircle(
        orb,
        2.5,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CelestialArcPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isNight != isNight ||
      oldDelegate.arcColor != arcColor;
}

class _QuickShortcutChip extends StatelessWidget {
  const _QuickShortcutChip({
    super.key,
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final ModuleAccent accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Brightness brightness = theme.brightness;
    final Color fg = accent.foreground(brightness);
    final Color tint = accent.tint(brightness);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: fg.withValues(alpha: 0.22)),
          boxShadow: AppShadows.softCard(brightness),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 17, color: fg),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompanionMiniCard extends StatelessWidget {
  const _CompanionMiniCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final ModuleAccent accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final Color fg = accent.foreground(brightness);
    final Color tint = accent.tint(brightness);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
        decoration: BoxDecoration(
          color: tint.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: fg.withValues(alpha: 0.24)),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: fg),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: fg,
                    ),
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

class _SmallDeckAction extends StatelessWidget {
  const _SmallDeckAction({
    super.key,
    required this.icon,
    required this.label,
    required this.accentFg,
    required this.accentTint,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accentFg;
  final Color accentTint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: accentTint,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: accentFg),
            const SizedBox(width: 5),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: accentFg,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tek dokunuşluk Sükûnet Modu — Yalnızca saat, sıradaki vakit ve huzurlu odak alanı (reklamsız).
class _SukunetModeScreen extends StatelessWidget {
  const _SukunetModeScreen({
    required this.today,
    required this.nextInfo,
    required this.cityName,
  });

  final DailyPrayerTimes today;
  final NextPrayerInfo nextInfo;
  final String cityName;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      backgroundColor: AppColors.nightGround,
      appBar: AppBar(
        backgroundColor: AppColors.nightGround,
        foregroundColor: AppColors.darkInkText,
        title: const Text('Sükûnet Modu'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                cityName,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: AppColors.matteBrassDark,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                nextInfo.nextPrayer.turkishLabel,
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: AppColors.darkInkText,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                nextInfo.formattedRemaining,
                style: theme.textTheme.displaySmall?.copyWith(
                  fontSize: 48,
                  fontFamily: AppTheme.bodyFontFamily,
                  color: AppColors.darkInkText,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Vakit saati: ${today.timeFor(nextInfo.nextPrayer)}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.darkMutedText,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
