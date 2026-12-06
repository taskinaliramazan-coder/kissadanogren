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
import '../../core/theme/app_theme.dart';
import '../../core/theme/vakit_atmosphere.dart';
import '../../core/time/clock_provider.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../core/widgets/pattern_painters.dart';
import '../kissa/kissa_library_screen.dart';
import '../prayer_times/prayer_times_models.dart';
import '../prayer_times/prayer_times_provider.dart';
import '../tools/goodness_garden_screen.dart';
import 'goodness_garden_provider.dart';

/// Faz 1 — Vakit Ana Ekranı:
/// 1. Başrolde Namaz Vakti Hero Kartı (`#132A46` -> `#1B6B68`, radius 24, padding 20,
///    konum seçici, `intl` yerel tarih, canlı geri sayım, 6 vaktin tamamı ve aktif vakitte
///    Mat Pirinç `#C69749` vurgusu — tekrarlı kısayol kutuları kaldırıldı).
/// 2. Bağlamsal Cuma Modu & Gece Rutini (yalnızca ilgili gün/saatte görünür).
/// 3. "Şu An Nasıl Hissediyorsun?" ruh hâli chip'leri (ayet, dua ve kıssa önerisi).
/// 4. "Günün Kıssası" kartı.
/// 5. "İyilik Bahçesi" özet kartı (`GoodnessFlowerWidget` + hızlı onay + bahçeyi aç).
class HomeVakitScreen extends ConsumerStatefulWidget {
  const HomeVakitScreen({
    super.key,
    required this.onOpenKissa,
    required this.onOpenQuran,
    required this.onOpenTasbih,
    this.onOpenReflection,
  });

  final VoidCallback onOpenKissa;
  final VoidCallback onOpenQuran;
  final VoidCallback onOpenTasbih;
  final VoidCallback? onOpenReflection;

  @override
  ConsumerState<HomeVakitScreen> createState() => _HomeVakitScreenState();
}

class _HomeVakitScreenState extends ConsumerState<HomeVakitScreen> {
  late final ValueNotifier<DateTime> _nowNotifier;
  Timer? _timer;

  bool _loadingFeed = false;
  bool _feedError = false;
  Map<String, dynamic> _dailyFeed = const <String, dynamic>{};
  List<Map<String, dynamic>> _rawStories = const <Map<String, dynamic>>[];
  String? _selectedMoodId;
  String _lastWidgetSyncKey = '';

  @override
  void initState() {
    super.initState();
    _nowNotifier = ValueNotifier<DateTime>(ref.read(clockProvider)());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) _nowNotifier.value = ref.read(clockProvider)();
    });
    Future<void>.microtask(_loadContent);
  }

  Future<void> _loadContent({bool showSpinner = false}) async {
    if (showSpinner && mounted) {
      setState(() {
        _loadingFeed = true;
        _feedError = false;
      });
    }
    try {
      final RemoteSyncService sync = ref.read(remoteSyncServiceProvider);
      final Map<String, dynamic> feed =
          await sync.loadModuleJson(RemoteModuleKey.dailyFeed);
      final Map<String, dynamic> kissaJson =
          await sync.loadModuleJson(RemoteModuleKey.kissalar);
      final List<Map<String, dynamic>> stories =
          (kissaJson['stories'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .toList();
      if (!mounted) return;
      setState(() {
        _dailyFeed = feed;
        _rawStories = stories;
        _loadingFeed = false;
        _feedError = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingFeed = false;
        _feedError = _dailyFeed.isEmpty && _rawStories.isEmpty;
      });
    }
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

  void _openSukunetMode(
    DailyPrayerTimes today,
    NextPrayerInfo nextInfo,
    String cityName,
    AppL10n l10n,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _SukunetModeScreen(
          today: today,
          nextInfo: nextInfo,
          cityName: cityName,
          l10n: l10n,
        ),
      ),
    );
  }

  KissaStory? _resolveStoryById(String? id, String langCode) {
    if (id == null || id.isEmpty || _rawStories.isEmpty) return null;
    for (final Map<String, dynamic> raw in _rawStories) {
      if ((raw['id'] ?? '').toString() == id) {
        return KissaStory.fromJson(raw, langCode);
      }
    }
    return null;
  }

  KissaStory _pickStoryOfTheDay(DateTime now, String langCode) {
    if (_rawStories.isNotEmpty) {
      final int dayOfYear =
          now.difference(DateTime(now.year, 1, 1)).inDays.abs();
      final Map<String, dynamic> raw =
          _rawStories[dayOfYear % _rawStories.length];
      return KissaStory.fromJson(raw, langCode);
    }
    return const KissaStory(
      id: 'kissa_fallback',
      category: 'bir_dakikalik',
      classification: 'Sahih Kaynak',
      topics: <String>['Sabır', 'Niyet'],
      moods: <String>['huzursuz'],
      readMinutes: 2,
      title: 'Ameller Niyetlere Göredir',
      body:
          'İnsanın her adımına değer katan, dışarıdan görünen gösteriş değil kalbinde taşıdığı hâlis niyettir. Samimiyetle atılan küçük bir adım, gönülleri aydınlatan büyük bir hayra dönüşür.',
      sourceRef: "Sahîh-i Buhârî, Bed'ü'l-Vahy, 1",
    );
  }

  List<Map<String, dynamic>> _moodItems() {
    final Object? raw = _dailyFeed['mood_guide'];
    if (raw is List && raw.isNotEmpty) {
      return raw.whereType<Map<String, dynamic>>().toList();
    }
    return const <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 'huzursuz',
        'label': <String, String>{
          'tr': 'Huzursuz',
          'en': 'Restless',
          'de': 'Unruhig',
          'ar': 'قلق',
        },
        'verse_arabic': 'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
        'verse_tr': "Dikkat edin, kalpler ancak Allah'ı anmakla huzura kavuşur.",
        'verse_ref': "Ra'd Suresi, 13:28",
        'dua_tr': "Allah'ım, kalbime sekînet ve gönlüme ferahlık indir.",
        'kissa_id': 'kissa_04',
      },
      <String, dynamic>{
        'id': 'yorgun',
        'label': <String, String>{
          'tr': 'Yorgun',
          'en': 'Weary',
          'de': 'Müde',
          'ar': 'متعب',
        },
        'verse_arabic': 'لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا',
        'verse_tr': 'Allah kişiye ancak gücünün yeteceği kadar yükler.',
        'verse_ref': 'Bakara Suresi, 2:286',
        'dua_tr':
            'Rabbimiz! Bize gücümüzün yetmeyeceği yükü yükleme, bizi bağışla.',
        'kissa_id': 'kissa_03',
      },
      <String, dynamic>{
        'id': 'sukurlu',
        'label': <String, String>{
          'tr': 'Şükürlü',
          'en': 'Grateful',
          'de': 'Dankbar',
          'ar': 'شاكر',
        },
        'verse_arabic': 'لَئِنْ شَكَرْتُمْ لَأَزِيدَنَّكُمْ',
        'verse_tr': 'Andolsun, eğer şükrederseniz elbette size nimetimi artırırım.',
        'verse_ref': 'İbrâhîm Suresi, 14:7',
        'dua_tr':
            "Allah'ım! Seni anmak ve Sana şükretmek için bana yardım et.",
        'kissa_id': 'kissa_06',
      },
    ];
  }

  void _openMoodSheet(
    Map<String, dynamic> mood,
    AppLanguage lang,
    AppL10n l10n,
  ) {
    final String id = (mood['id'] ?? '').toString();
    setState(() => _selectedMoodId = id);
    final String label = RemoteSyncService.pickLocalized(mood['label'], lang.code);
    final String arabic = (mood['verse_arabic'] ?? '').toString();
    final String verseText = RemoteSyncService.pickLocalized(
      mood['verse'] ?? mood['verse_tr'],
      lang.code,
    );
    final String verseRef = (mood['verse_ref'] ?? '').toString();
    final String duaText = RemoteSyncService.pickLocalized(
      mood['dua'] ?? mood['dua_tr'],
      lang.code,
    );
    final KissaStory? recommended =
        _resolveStoryById(mood['kissa_id']?.toString(), lang.code);

    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (BuildContext ctx) {
        return AppBottomSheetShell(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.aegeanPetrolDark
                            : AppColors.aegeanPetrol,
                        borderRadius: BorderRadius.circular(AppTheme.chipRadius),
                      ),
                      child: Text(
                        label,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: isDark
                              ? AppColors.darkInkText
                              : AppColors.cardSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: l10n.t('close'),
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (arabic.isNotEmpty) ...[
                  Text(
                    arabic,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: AppTheme.arabicScriptStyle(
                      fontSize: 25,
                      height: 1.9,
                      color: isDark
                          ? AppColors.darkInkText
                          : AppColors.lapisPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Text(
                  '“$verseText”',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (verseRef.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    verseRef,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: isDark
                          ? AppColors.matteBrassDark
                          : AppColors.champagneGoldDeep,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkSoftSurface
                        : AppColors.lightSoftSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark ? AppColors.darkLine : AppColors.lightLine,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.t('duaLabel'),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: isDark
                              ? AppColors.darkAccent
                              : AppColors.aegeanPetrol,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(duaText, style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (recommended != null)
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => KissaReaderScreen(story: recommended),
                        ),
                      );
                    },
                    icon: const Icon(Icons.auto_stories_outlined, size: 19),
                    label: Text(
                      l10n.t('readRecommendedKissa'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  )
                else
                  OutlinedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      widget.onOpenKissa();
                    },
                    child: Text(
                      l10n.t('allStories'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openNightRoutineSheet(AppL10n l10n) {
    final ThemeData theme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: false,
      builder: (BuildContext ctx) {
        return AppBottomSheetShell(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.t('nightRoutine'), style: theme.textTheme.headlineSmall),
              const SizedBox(height: 6),
              Text(
                l10n.t('nightRoutineDesc'),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.menu_book_outlined),
                title: Text(l10n.t('nightMulkTitle')),
                subtitle: Text(l10n.t('nightMulkSubtitle')),
                onTap: () {
                  Navigator.of(ctx).pop();
                  widget.onOpenQuran();
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.auto_stories_outlined),
                title: Text(l10n.t('nightKissaTitle')),
                subtitle: Text(l10n.t('nightKissaSubtitle')),
                onTap: () {
                  Navigator.of(ctx).pop();
                  widget.onOpenKissa();
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.grain_rounded),
                title: Text(l10n.t('nightTasbihTitle')),
                subtitle: Text(l10n.t('nightTasbihSubtitle')),
                onTap: () {
                  Navigator.of(ctx).pop();
                  widget.onOpenTasbih();
                },
              ),
              const Divider(height: 20),
              Text(
                'بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا',
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: AppTheme.arabicScriptStyle(
                  fontSize: 23,
                  height: 1.85,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.t('nightDuaMeal'),
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium,
              ),
            ],
          ),
        );
      },
    );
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

  ({String label, String countdown}) _buildCountdown({
    required DateTime now,
    required DailyPrayerTimes today,
    required DailyPrayerTimes? tomorrow,
    required NextPrayerInfo nextInfo,
    required bool isRamadan,
    required AppL10n l10n,
  }) {
    if (isRamadan) {
      final DateTime fajr = today.dateTimeFor(PrayerName.fajr);
      final DateTime maghrib = today.dateTimeFor(PrayerName.maghrib);
      if (now.isAfter(fajr) && now.isBefore(maghrib)) {
        return (
          label: l10n.t('iftarCountdown'),
          countdown: _formatDuration(maghrib.difference(now)),
        );
      }
      final DateTime nextFajr = now.isBefore(fajr)
          ? fajr
          : (tomorrow?.dateTimeFor(PrayerName.fajr) ??
              fajr.add(const Duration(days: 1)));
      return (
        label: l10n.t('sahurCountdown'),
        countdown: _formatDuration(nextFajr.difference(now)),
      );
    }
    return (
      label: '${l10n.t('nextPrayer')}: ${l10n.prayerName(nextInfo.nextPrayer)}',
      countdown: nextInfo.formattedRemaining,
    );
  }

  String _formatDuration(Duration d) {
    final Duration safe = d.isNegative ? Duration.zero : d;
    final String hh = safe.inHours.toString().padLeft(2, '0');
    final String mm = (safe.inMinutes % 60).toString().padLeft(2, '0');
    final String ss = (safe.inSeconds % 60).toString().padLeft(2, '0');
    return '$hh:$mm:$ss';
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
    final String displayName = ref.watch(userDisplayNameProvider);
    final int hijriOffset = ref.watch(hijriOffsetDaysProvider);
    final RemoteAppConfig? remoteConfig =
        ref.watch(remoteConfigProvider).asData?.value;
    final ThemeData theme = Theme.of(context);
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
        final Color brassHighlight =
            isDark ? AppColors.matteBrassDark : AppColors.matteBrass;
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

        final String gregorianLabel = formatLocalizedDate(
          context,
          now,
          pattern: 'd MMMM, EEE',
        );
        final List<Map<String, dynamic>> moods = _moodItems();
        final KissaStory storyOfDay = _pickStoryOfTheDay(now, lang.code);
        final String todayKey = formatDateKey(now);
        final bool doneCharityToday = garden.isCompletedOn(todayKey);

        return SingleChildScrollView(
          key: const ValueKey<String>('home_vakit_screen'),
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTheme.pageHorizontalPadding,
            8,
            AppTheme.pageHorizontalPadding,
            24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── 1. NAMAZ VAKTİ HERO KARTI (radius 24, padding 20, #132A46 -> #1B6B68) ──
              Container(
                key: const ValueKey<String>('vakit_hero_card'),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                    colors: atmosphere.gradientColors,
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.heroRadius),
                  border: Border.all(
                    color: brassHighlight.withValues(alpha: 0.36),
                    width: 1,
                  ),
                  boxShadow: AppShadows.heroCard(brightness),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.heroRadius - 1),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: CornerGirihPainter(
                              color: atmosphere.accentColor,
                              opacity: 0.08,
                              showBottomLeft: true,
                            ),
                          ),
                        ),
                      ),
                      PositionedDirectional(
                        top: -40,
                        end: -30,
                        child: IgnorePointer(
                          child: Container(
                            width: 150,
                            height: 150,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: <Color>[
                                  atmosphere.accentColor.withValues(alpha: 0.22),
                                  atmosphere.accentColor.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Üst satır: Şehir seçici + Tarih + Sükûnet Modu
                            Row(
                              children: [
                                Flexible(
                                  flex: 4,
                                  child: Material(
                                    color: atmosphere.foregroundColor
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(
                                      AppTheme.chipRadius,
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: InkWell(
                                      key: const ValueKey<String>(
                                        'vakit_city_button',
                                      ),
                                      onTap: () =>
                                          _openCityPicker(prayerState.city),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.location_on_outlined,
                                              size: 14,
                                              color: atmosphere.accentColor,
                                            ),
                                            const SizedBox(width: 4),
                                            Flexible(
                                              child: Text(
                                                prayerState.city.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme
                                                    .textTheme.labelSmall
                                                    ?.copyWith(
                                                  color: atmosphere
                                                      .foregroundColor,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 2),
                                            Icon(
                                              Icons.keyboard_arrow_down_rounded,
                                              size: 14,
                                              color: atmosphere
                                                  .mutedForegroundColor,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 4,
                                  child: Text(
                                    gregorianLabel,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: atmosphere.mutedForegroundColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  flex: 3,
                                  child: Align(
                                    alignment: AlignmentDirectional.centerEnd,
                                    child: Material(
                                      color: atmosphere.foregroundColor
                                          .withValues(alpha: 0.12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppTheme.chipRadius,
                                        ),
                                        side: BorderSide(
                                          color: atmosphere.accentColor
                                              .withValues(alpha: 0.55),
                                          width: 0.9,
                                        ),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: InkWell(
                                        key: const ValueKey<String>(
                                          'vakit_sukunet_button',
                                        ),
                                        onTap: () => _openSukunetMode(
                                          today,
                                          nextInfo,
                                          prayerState.city.name,
                                          l10n,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              l10n.t('sukunetMode'),
                                              maxLines: 1,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color:
                                                    atmosphere.foregroundColor,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            // Orta blok: Geri sayım + Gökyüzü yayı
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        hijri.formattedTurkish(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: atmosphere.accentColor,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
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
                                        alignment:
                                            AlignmentDirectional.centerStart,
                                        child: Text(
                                          heroCountdown.countdown,
                                          key: const ValueKey<String>(
                                            'vakit_hero_countdown',
                                          ),
                                          style: theme.textTheme.displaySmall
                                              ?.copyWith(
                                            fontFamily: AppTheme.bodyFontFamily,
                                            fontSize: 36,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.8,
                                            color: atmosphere.foregroundColor,
                                            fontFeatures:
                                                AppTheme.tabularFigures,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                SizedBox(
                                  width: 90,
                                  height: 58,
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
                            const SizedBox(height: 16),

                            // Alt şerit: 6 vaktin tamamı (aktif vakitte Mat Pirinç vurgusu)
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                children: [
                                  for (final PrayerName p
                                      in PrayerName.values) ...[
                                    Expanded(
                                      child: Builder(
                                        builder: (BuildContext context) {
                                          final bool isCurrent =
                                              p == nextInfo.currentPrayer;
                                          final bool isNext =
                                              p == nextInfo.nextPrayer;
                                          return Container(
                                            key: ValueKey<String>(
                                              'hero_prayer_${p.name}',
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 7,
                                              horizontal: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isCurrent
                                                  ? brassHighlight.withValues(
                                                      alpha: 0.28,
                                                    )
                                                  : Colors.transparent,
                                              borderRadius:
                                                  BorderRadius.circular(11),
                                              border: isCurrent
                                                  ? Border.all(
                                                      color: brassHighlight,
                                                      width: 1.2,
                                                    )
                                                  : (isNext
                                                      ? Border.all(
                                                          color: atmosphere
                                                              .foregroundColor
                                                              .withValues(
                                                                alpha: 0.26,
                                                              ),
                                                          width: 0.8,
                                                        )
                                                      : null),
                                            ),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  _prayerIcon(p),
                                                  size: 13,
                                                  color: isCurrent
                                                      ? atmosphere.accentColor
                                                      : atmosphere
                                                          .mutedForegroundColor
                                                          .withValues(
                                                            alpha: 0.82,
                                                          ),
                                                ),
                                                const SizedBox(height: 3),
                                                FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child: Text(
                                                    l10n.prayerName(p),
                                                    maxLines: 1,
                                                    style: theme
                                                        .textTheme.labelSmall
                                                        ?.copyWith(
                                                      fontSize: 9.5,
                                                      fontWeight: isCurrent
                                                          ? FontWeight.w800
                                                          : FontWeight.w600,
                                                      color: isCurrent
                                                          ? atmosphere
                                                              .accentColor
                                                          : atmosphere
                                                              .mutedForegroundColor,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child: Text(
                                                    today.timeFor(p),
                                                    style: theme
                                                        .textTheme.labelSmall
                                                        ?.copyWith(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: atmosphere
                                                          .foregroundColor,
                                                      fontFeatures: AppTheme
                                                          .tabularFigures,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        },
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

              // ── BAĞLAMSAL CUMA MODU (yalnızca Cuma) ──
              if (isFriday) ...[
                const SizedBox(height: AppTheme.cardGap),
                AppStandardCard(
                  key: const ValueKey<String>('vakit_friday_mode_strip'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  backgroundColor: AppColors.accentTasbih.tint(brightness),
                  borderColor: AppColors.accentTasbih
                      .foreground(brightness)
                      .withValues(alpha: 0.35),
                  onTap: widget.onOpenQuran,
                  child: Row(
                    children: [
                      Icon(
                        Icons.mosque_outlined,
                        size: 20,
                        color: AppColors.accentTasbih.foreground(brightness),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.t('fridayMode'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: AppColors.accentTasbih
                                    .foreground(brightness),
                              ),
                            ),
                            Text(
                              l10n.t('fridayKehfHint'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l10n.t('fridayOpenKehf'),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppColors.accentTasbih.foreground(brightness),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // ── BAĞLAMSAL GECE RUTİNİ (20:00 – 04:00) ──
              if (isNightRoutineTime) ...[
                const SizedBox(height: AppTheme.cardGap),
                AppStandardCard(
                  key: const ValueKey<String>('vakit_night_routine_button'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  backgroundColor: AppColors.accentVakit.tint(brightness),
                  borderColor: AppColors.accentVakit
                      .foreground(brightness)
                      .withValues(alpha: 0.25),
                  onTap: () => _openNightRoutineSheet(l10n),
                  child: Row(
                    children: [
                      Icon(
                        Icons.bedtime_outlined,
                        size: 20,
                        color: AppColors.accentVakit.foreground(brightness),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.t('nightRoutine'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: AppColors.accentVakit
                                    .foreground(brightness),
                              ),
                            ),
                            Text(
                              l10n.t('nightRoutineHint'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: AppColors.accentVakit.foreground(brightness),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: AppTheme.sectionGap),

              // ── 2. "ŞU AN NASIL HİSSEDİYORSUN?" CHIP'LERİ ──
              AppSectionHeader(
                key: const ValueKey<String>('vakit_mood_section'),
                title: l10n.t('howDoYouFeel'),
                subtitle: l10n.t('howDoYouFeelHint'),
              ),
              const SizedBox(height: AppTheme.cardGap),
              if (_loadingFeed && _dailyFeed.isEmpty)
                const AppLoadingState(compact: true)
              else if (_feedError)
                AppErrorRetryState(
                  onRetry: () => _loadContent(showSpinner: true),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final Map<String, dynamic> mood in moods)
                      AppPillChip(
                        key: ValueKey<String>('vakit_mood_${mood['id']}'),
                        label: RemoteSyncService.pickLocalized(
                          mood['label'],
                          lang.code,
                        ),
                        selected: _selectedMoodId == mood['id']?.toString(),
                        onTap: () => _openMoodSheet(mood, lang, l10n),
                      ),
                  ],
                ),

              const SizedBox(height: AppTheme.sectionGap),

              // ── 3. "GÜNÜN KISSASI" KARTI ──
              AppSectionHeader(
                title: l10n.t('storyOfTheDay'),
                trailing: TextButton(
                  onPressed: widget.onOpenKissa,
                  child: Text(
                    l10n.t('allStories'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              AppStandardCard(
                key: const ValueKey<String>('vakit_daily_kissa_card'),
                padding: const EdgeInsets.all(18),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => KissaReaderScreen(story: storyOfDay),
                    ),
                  );
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accentKissa.tint(brightness),
                            borderRadius: BorderRadius.circular(
                              AppTheme.chipRadius,
                            ),
                          ),
                          child: Text(
                            storyOfDay.classification,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color:
                                  AppColors.accentKissa.foreground(brightness),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${storyOfDay.readMinutes} ${l10n.t('minuteReadSuffix')}',
                            textAlign: TextAlign.end,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      storyOfDay.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      storyOfDay.body,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            storyOfDay.sourceRef,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: isDark
                                  ? AppColors.darkAccent
                                  : AppColors.aegeanPetrol,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton(
                          key: const ValueKey<String>('vakit_read_kissa_btn'),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    KissaReaderScreen(story: storyOfDay),
                              ),
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: isDark
                                ? AppColors.aegeanPetrolDark
                                : AppColors.lapisPrimary,
                            foregroundColor: isDark
                                ? AppColors.darkInkText
                                : AppColors.cardSurface,
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                          ),
                          child: Text(
                            l10n.t('storyOfTheDayCta'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppTheme.sectionGap),

              // ── 4. "İYİLİK BAHÇESİ" ÖZET KARTI ──
              AppSectionHeader(
                title: l10n.goodnessGardenTitle(displayName),
                trailing: TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const GoodnessGardenScreen(),
                      ),
                    );
                  },
                  child: Text(
                    l10n.t('openGarden'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              AppStandardCard(
                key: const ValueKey<String>('vakit_goodness_card'),
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 78,
                          height: 78,
                          child: GoodnessFlowerWidget(
                            stage: garden.currentStage,
                            petalsFilled: garden.petalsInCurrentCycle,
                            size: 74,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                doneCharityToday
                                    ? l10n.t('charityDoneToday')
                                    : l10n.t('charityQuestion'),
                                style: theme.textTheme.titleSmall,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${garden.currentStage.localizedLabel(l10n)} · ${garden.waterDrops} ${l10n.t('gardenWaterDrops')}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: isDark
                                      ? AppColors.darkAccent
                                      : AppColors.aegeanPetrol,
                                  fontFeatures: AppTheme.tabularFigures,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            key: const ValueKey<String>(
                              'charity_confirm_button',
                            ),
                            onPressed: doneCharityToday
                                ? null
                                : () => ref
                                    .read(goodnessGardenProvider.notifier)
                                    .markTodayDone(),
                            style: FilledButton.styleFrom(
                              backgroundColor: isDark
                                  ? AppColors.aegeanPetrolDark
                                  : AppColors.aegeanPetrol,
                              foregroundColor: AppColors.cardSurface,
                            ),
                            icon: Icon(
                              doneCharityToday
                                  ? Icons.check_circle_rounded
                                  : Icons.volunteer_activism_outlined,
                              size: 18,
                            ),
                            label: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                doneCharityToday
                                    ? l10n.t('saved')
                                    : l10n.t('charityConfirm'),
                                maxLines: 1,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const GoodnessGardenScreen(),
                              ),
                            );
                          },
                          child: Text(
                            l10n.t('openGarden'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Hero kart içindeki Güneş / Hilal ilerleme yayı.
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
    final double r = math.min(size.width * 0.44, size.height * 0.80);
    final Offset center = Offset(size.width / 2, size.height - 6);
    final Rect arcRect = Rect.fromCircle(center: center, radius: r);

    final Paint horizon = Paint()
      ..color = trackColor.withValues(alpha: 0.45)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(center.dx - r - 6, center.dy),
      Offset(center.dx + r + 6, center.dy),
      horizon,
    );

    final Paint track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arcRect, math.pi, math.pi, false, track);

    final Paint active = Paint()
      ..color = arcColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arcRect, math.pi, math.pi * progress, false, active);

    final double angle = math.pi + math.pi * progress;
    final Offset orb = Offset(
      center.dx + math.cos(angle) * r,
      center.dy + math.sin(angle) * r,
    );

    canvas.drawCircle(
      orb,
      11,
      Paint()..color = arcColor.withValues(alpha: 0.24),
    );
    canvas.drawCircle(orb, 6.0, Paint()..color = arcColor);
    if (isNight) {
      canvas.drawCircle(
        Offset(orb.dx + 2.4, orb.dy - 1.2),
        4.6,
        Paint()..color = AppColors.lapisPrimary,
      );
    } else {
      canvas.drawCircle(
        orb,
        2.5,
        Paint()..color = Colors.white.withValues(alpha: 0.90),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CelestialArcPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isNight != isNight ||
      oldDelegate.arcColor != arcColor;
}

/// Tek dokunuşluk Sükûnet Modu — Reklamsız, dingin odak ekranı.
class _SukunetModeScreen extends StatelessWidget {
  const _SukunetModeScreen({
    required this.today,
    required this.nextInfo,
    required this.cityName,
    required this.l10n,
  });

  final DailyPrayerTimes today;
  final NextPrayerInfo nextInfo;
  final String cityName;
  final AppL10n l10n;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      backgroundColor: AppColors.nightGround,
      appBar: AppBar(
        backgroundColor: AppColors.nightGround,
        foregroundColor: AppColors.darkInkText,
        title: Text(l10n.t('sukunetModeTitle')),
      ),
      body: SafeArea(
        child: Center(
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
                  l10n.prayerName(nextInfo.nextPrayer),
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
                  '${l10n.t('prayerTimeAt')}: ${today.timeFor(nextInfo.nextPrayer)}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.darkMutedText,
                    fontFeatures: AppTheme.tabularFigures,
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
