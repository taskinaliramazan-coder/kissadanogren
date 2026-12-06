import 'dart:async';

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
import 'goodness_garden_provider.dart';

/// Bölüm 5.1 — %100 Zero-Scroll Vakit (Namaz Saati) Ana Giriş Ekranı:
/// - Blok 1: Vakte Duyarlı Dinamik Hero Kartı (CornerGirihPainter, Ramazan İftar/Sahur, Sükûnet Modu, 6 vakit tek satır)
/// - Blok 2: Tek Satırda 4 Hızlı Kısayol (Kıssa · Kur'an Dinle · Kaza Namazı · Aylık Vakit)
/// - Blok 3: 4 Sekmeli Manevi Deste (Ayet · Hadis · Dua · İyilik Çiçeği)
/// - Bağlamsal Cuma Modu (yalnızca Cuma günleri) & Gece Rutini (Yatsı sonrası)
class HomeVakitScreen extends ConsumerStatefulWidget {
  const HomeVakitScreen({
    super.key,
    required this.onOpenKissa,
    required this.onOpenQuran,
    required this.onOpenTasbih,
  });

  final VoidCallback onOpenKissa;
  final VoidCallback onOpenQuran;
  final VoidCallback onOpenTasbih;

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
                title: const Text('Günün Kıssasını Dinle'),
                subtitle: const Text('Sesli anlatım ve tefekkür notu'),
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
    final bool isDark = theme.brightness == Brightness.dark;
    final Color copper =
        isDark ? AppColors.dawnCopperDark : AppColors.dawnCopper;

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
          brightness: theme.brightness,
        );

        // Ramazan modunda otomatik İftara / Sahura Kalan Süre hesabı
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

        return SingleChildScrollView(
          key: const ValueKey<String>('home_vakit_screen'),
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── BLOK 1: Vakte Duyarlı Dinamik Hero Kartı ──
              Container(
                key: const ValueKey<String>('vakit_hero_card'),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: atmosphere.gradientColors,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: atmosphere.borderColor, width: 1),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(17),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: CornerGirihPainter(
                              color: atmosphere.accentColor,
                              opacity: 0.08,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Üst satır: Şehir + Hicri Tarih + Sükûnet Modu
                            Row(
                              children: [
                                InkWell(
                                  key: const ValueKey<String>(
                                      'vakit_city_button'),
                                  onTap: () =>
                                      _openCityPicker(prayerState.city),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.location_on_outlined,
                                        size: 15,
                                        color: atmosphere.accentColor,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        prayerState.city.name,
                                        style: theme.textTheme.labelLarge
                                            ?.copyWith(
                                          color: atmosphere.foregroundColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    hijri.formattedTurkish(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: atmosphere.accentColor,
                                    ),
                                  ),
                                ),
                                InkWell(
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
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: atmosphere.foregroundColor
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(99),
                                      border: Border.all(
                                        color: atmosphere.accentColor
                                            .withValues(alpha: 0.45),
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Text(
                                      l10n.t('sukunetMode'),
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: atmosphere.foregroundColor,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            // Orta satır: Sıradaki vakit / Ramazan İftar-Sahur geri sayımı
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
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
                                      const SizedBox(height: 2),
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
                                            fontWeight: FontWeight.w700,
                                            color: atmosphere.foregroundColor,
                                            fontFeatures:
                                                AppTheme.tabularFigures,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  atmosphere.label,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: atmosphere.accentColor,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            // Alt şerit: 6 vakit tek yatay satırda
                            Row(
                              children: [
                                for (final PrayerName p
                                    in PrayerName.values) ...[
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 5,
                                        horizontal: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: p == nextInfo.nextPrayer
                                            ? atmosphere.accentColor
                                                .withValues(alpha: 0.22)
                                            : atmosphere.foregroundColor
                                                .withValues(alpha: 0.06),
                                        borderRadius: BorderRadius.circular(8),
                                        border: p == nextInfo.nextPrayer
                                            ? Border.all(
                                                color: atmosphere.accentColor,
                                                width: 0.8,
                                              )
                                            : null,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            p.turkishLabel,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                              fontSize: 10,
                                              color: p == nextInfo.nextPrayer
                                                  ? atmosphere.accentColor
                                                  : atmosphere
                                                      .mutedForegroundColor,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              today.timeFor(p),
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                                color:
                                                    atmosphere.foregroundColor,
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
                                    const SizedBox(width: 4),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // ── BAĞLAMSAL CUMA MODU (yalnızca Cuma günü görünür) ──
              if (isFriday) ...[
                Container(
                  key: const ValueKey<String>('vakit_friday_mode_strip'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: copper.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: copper.withValues(alpha: 0.45)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.mosque_outlined, size: 17, color: copper),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Cuma Modu • Salavat: ${garden.fridaySalawatDate == todayKey ? garden.fridaySalawatCount : 0}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurface,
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
                const SizedBox(height: 10),
              ],

              // ── BLOK 2: Tek Satırda 4 Hızlı Kısayol ──
              Row(
                key: const ValueKey<String>('vakit_shortcuts_row'),
                children: [
                  Expanded(
                    child: _QuickShortcutChip(
                      key: const ValueKey<String>('shortcut_kissa'),
                      icon: Icons.auto_stories_outlined,
                      label: l10n.t('shortcutKissa'),
                      onTap: widget.onOpenKissa,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: _QuickShortcutChip(
                      key: const ValueKey<String>('shortcut_quran'),
                      icon: Icons.headphones_outlined,
                      label: l10n.t('shortcutQuran'),
                      onTap: widget.onOpenQuran,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: _QuickShortcutChip(
                      key: const ValueKey<String>('shortcut_qada'),
                      icon: Icons.fact_check_outlined,
                      label: l10n.t('shortcutQada'),
                      onTap: _openQadaSheet,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: _QuickShortcutChip(
                      key: const ValueKey<String>('shortcut_monthly'),
                      icon: Icons.calendar_month_outlined,
                      label: l10n.t('shortcutMonthly'),
                      onTap: () =>
                          _openMonthlySheet(upcoming, prayerState.city.name),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // ── BLOK 3: 4 Sekmeli Manevi Deste (Ayet · Hadis · Dua · İyilik Çiçeği) ──
              TezhipFrameBox(
                key: const ValueKey<String>('vakit_spiritual_deck'),
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        for (final (int idx, String label) in <(int, String)>[
                          (0, l10n.t('deckAyet')),
                          (1, l10n.t('deckHadis')),
                          (2, l10n.t('deckDua')),
                          (3, l10n.t('deckCharity')),
                        ]) ...[
                          Expanded(
                            child: InkWell(
                              key: ValueKey<String>('deck_tab_$idx'),
                              onTap: () => setState(() => _deckIndex = idx),
                              borderRadius: BorderRadius.circular(10),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 7),
                                decoration: BoxDecoration(
                                  color: _deckIndex == idx
                                      ? scheme.primary
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  label,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: _deckIndex == idx
                                        ? scheme.onPrimary
                                        : scheme.onSurfaceVariant,
                                    fontWeight: _deckIndex == idx
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (idx < 3) const SizedBox(width: 4),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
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
                        langCode: lang.code,
                      )
                    else
                      _buildGoodnessFlowerTab(
                        context: context,
                        l10n: l10n,
                        garden: garden,
                        doneToday: doneCharityToday,
                        copper: copper,
                      ),
                  ],
                ),
              ),

              // ── BAĞLAMSAL GECE RUTİNİ (Yatsı sonrası) ──
              if (isNightRoutineTime) ...[
                const SizedBox(height: 10),
                InkWell(
                  key: const ValueKey<String>('vakit_night_routine_button'),
                  onTap: _openNightRoutineSheet,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.matteBrass.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.bedtime_outlined,
                          size: 18,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${l10n.t('nightRoutine')} • Mülk Suresi, 33\'lü Tesbihat & Uyku Duası',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, size: 18),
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
    required String langCode,
  }) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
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
          Text(
            arabic,
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppTheme.arabicFontFamily,
              fontSize: 20,
              height: 1.55,
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: 6),
        ],
        Text(
          body,
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontFamily: AppTheme.displayFontFamily,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          sourceRef,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            _SmallDeckAction(
              icon: Icons.copy_rounded,
              label: 'Kopyala',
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
    required Color copper,
  }) {
    final ThemeData theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GoodnessFlowerWidget(stage: garden.currentStage, size: 68),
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
                '${garden.currentStage.label} • ${garden.totalDeeds} iyilik • ${garden.bloomedFlowersCount} açan çiçek',
                style: theme.textTheme.labelSmall?.copyWith(color: copper),
              ),
              const SizedBox(height: 8),
              if (!doneToday)
                FilledButton.tonal(
                  key: const ValueKey<String>('charity_confirm_button'),
                  onPressed: () =>
                      ref.read(goodnessGardenProvider.notifier).markTodayDone(),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(120, 38),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                  ),
                  child: Text(l10n.t('charityConfirm')),
                )
              else
                Text(
                  l10n.t('charityGentleHint'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickShortcutChip extends StatelessWidget {
  const _QuickShortcutChip({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: scheme.outline),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 19, color: scheme.primary),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w600,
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
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: scheme.primary),
            const SizedBox(width: 4),
            Text(label, style: theme.textTheme.labelSmall),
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
