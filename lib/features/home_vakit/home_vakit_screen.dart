import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/audio_player_service.dart';
import '../../core/audio/narration_audio_service.dart';
import '../../core/constants/turkey_cities.dart';
import '../../core/database/app_database.dart' show TasbihSession;
import '../../core/l10n/app_l10n.dart';
import '../../core/location/city_picker_sheet.dart';
import '../../core/services/home_widget_service.dart';
import '../../core/services/prayer_service.dart';
import '../../core/services/remote_sync_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_visual_kit.dart';
import '../../core/theme/appearance_provider.dart';
import '../../core/time/clock_provider.dart';
import '../../core/widgets/app_svg_icons.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../core/widgets/pattern_painters.dart';
import '../../core/widgets/share_card_studio.dart';
import '../alarm/alarm_hub_screen.dart';
import '../favorites/favorites_provider.dart';
import '../friday_messages/friday_messages_screen.dart';
import '../navigation/worship_hub_screen.dart'
    show DaysAndCalendarScreen, MonthlyImsakiyeScreen;
import '../notes/besmele_defteri_screen.dart';
import '../prayer_times/prayer_times_models.dart';
import '../prayer_times/prayer_times_provider.dart';
import '../religious_days/religious_days_screen.dart';
import '../settings/settings_screen.dart';
import '../tasbih/tasbih_controller.dart';
import '../tools/goodness_garden_screen.dart';
import 'goodness_garden_provider.dart';
import 'vakit_appearance_sheet.dart';

/// Referans tasarıma birebir uygun Faz 1 Ana Ekranı (`Vakit`):
/// 1. Üst Bar: Şehir çipi (`Niğde` vb.) + zamana duyarlı karşılama + dairesel cam Bildirim & Ayarlar
/// 2. Yırtılabilir Takvim Yaprağı Kartı: üst tırtık, 2px ilerleme çizgisi, tarih + `Aa` butonu,
///    `Bugüne Dön` çipi, kalın puntolu tabular geri sayım, 6 vakit (`Dev` -> `3×2` ızgara)
///    ve vakit saatleriyle asla çakışmayan alt kıvrık köşeler (`5 Ara` / `7 Ara`)
/// 3. 5'li Hızlı Erişim: `Kur'an`, `Tesbih`, `Camiler`, `İmsakiye`, `Kıssalar`
/// 4. Kaydırmalı `Ayet · Hadis · Dua` Kartı (`PageView(viewportFraction: 0.90)`) + detay çekmecesi
/// 5. 2'li Bento Satırı: Solda gradient `Cuma Mesajları`, sağda `İyilik Bahçesi`
class HomeVakitScreen extends ConsumerStatefulWidget {
  const HomeVakitScreen({
    super.key,
    required this.onOpenKissa,
    required this.onOpenQuran,
    required this.onOpenTasbih,
    this.onOpenMosques,
    this.onOpenReflection,
  });

  final VoidCallback onOpenKissa;
  final VoidCallback onOpenQuran;
  final VoidCallback onOpenTasbih;
  final VoidCallback? onOpenMosques;
  final VoidCallback? onOpenReflection;

  @override
  ConsumerState<HomeVakitScreen> createState() => _HomeVakitScreenState();
}

class _HomeVakitScreenState extends ConsumerState<HomeVakitScreen>
    with SingleTickerProviderStateMixin {
  late final ValueNotifier<DateTime> _nowNotifier;
  late final AnimationController _tearController;
  late final PageController _spiritualPageController;
  Timer? _timer;

  int _dayOffset = 0;
  int _tearDirection = 1; // +1 sonraki gün, -1 önceki gün
  double _dragDx = 0.0;
  bool _isTearing = false;
  int _spiritualIndex = 0;
  Map<String, dynamic> _dailyFeed = const <String, dynamic>{};
  List<_TarihteBugunEvent> _tarihteEvents = const <_TarihteBugunEvent>[];
  String _lastWidgetSyncKey = '';

  @override
  void initState() {
    super.initState();
    _nowNotifier = ValueNotifier<DateTime>(ref.read(clockProvider)());
    _tearController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _spiritualPageController = PageController(viewportFraction: 0.90);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) _nowNotifier.value = ref.read(clockProvider)();
    });
    Future<void>.microtask(_loadDailyFeed);
    Future<void>.microtask(_loadTarihteBugun);
  }

  Future<void> _loadTarihteBugun() async {
    try {
      final ByteData bytes =
          await rootBundle.load('assets/data/library/tarihte_bugun.json');
      final String raw = utf8.decode(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        allowMalformed: true,
      );
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      final List<_TarihteBugunEvent> parsed =
          (decoded['items'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map(_TarihteBugunEvent.fromJson)
              .where((_TarihteBugunEvent e) => e.title.isNotEmpty)
              .toList();
      if (!mounted || parsed.isEmpty) return;
      setState(() => _tarihteEvents = parsed);
    } catch (_) {}
  }

  _TarihteBugunEvent _pickTarihteBugun(DateTime date) {
    if (_tarihteEvents.isEmpty) {
      return const _TarihteBugunEvent(
        id: 'tb_fallback',
        month: 3,
        day: 13,
        hijriDate: '17 Ramazan 2',
        gregorianYear: 624,
        title: 'Bedir Gazvesi ve İlme Verilen Değer',
        summary:
            'Esirlerin on Müslüman çocuğa okuma-yazma öğretmesi karşılığında serbest bırakılması tarihe geçti.',
        body:
            'Hicretin ikinci yılında gerçekleşen Bedir Gazvesi sonrasında okuryazar esirlerin on Müslüman çocuğa okuma-yazma öğretmeleri karşılığında serbest bırakılması, İslam medeniyetinin ilme verdiği önemin somut nişanesi oldu.',
        category: 'Asr-ı Saadet',
        source: 'Sahîh-i Buhârî, Meğâzî, 8; TDV İslâm Ansiklopedisi, "Bedir" md.',
      );
    }
    // 1) Birebir ay + gün eşleşmesi
    for (final _TarihteBugunEvent ev in _tarihteEvents) {
      if (ev.month == date.month && ev.day == date.day) return ev;
    }
    // 2) Aynı aydaki en yakın tarihli olay
    final List<_TarihteBugunEvent> sameMonth = _tarihteEvents
        .where((_TarihteBugunEvent e) => e.month == date.month)
        .toList();
    if (sameMonth.isNotEmpty) {
      sameMonth.sort(
        (_TarihteBugunEvent a, _TarihteBugunEvent b) =>
            (a.day - date.day).abs().compareTo((b.day - date.day).abs()),
      );
      return sameMonth[date.day % sameMonth.length];
    }
    // 3) Hiçbir gün boş kalmasın: deterministik yıl günü indeksi
    final int dayOfYear = date.difference(DateTime(date.year, 1, 1)).inDays.abs();
    return _tarihteEvents[dayOfYear % _tarihteEvents.length];
  }

  void _openTarihteBugunSheet(_TarihteBugunEvent initialEv, AppL10n l10n) {
    final ThemeData theme = Theme.of(context);
    final AppColorTokens tokens = AppColorTokens.of(context);
    final List<_TarihteBugunEvent> pool = _tarihteEvents.isNotEmpty
        ? _tarihteEvents
        : <_TarihteBugunEvent>[initialEv];
    int currentIdx = pool.indexWhere((_TarihteBugunEvent e) => e.id == initialEv.id);
    if (currentIdx < 0) currentIdx = 0;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext sheetCtx, StateSetter setSheetState) {
            final _TarihteBugunEvent ev = pool[currentIdx];
            return AppBottomSheetShell(
              key: const ValueKey<String>('vakit_tarihte_bugun_sheet'),
              padding: const EdgeInsetsDirectional.fromSTEB(20, 10, 20, 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            gradient: tokens.primaryLinearGradient,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '${ev.gregorianYear} · ${ev.hijriDate}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: tokens.onAccent,
                              fontWeight: FontWeight.w700,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ),
                        const Spacer(),
                        QuickShareIconButton(
                          size: 34,
                          iconSize: 17,
                          compact: true,
                          payload: QuickSharePayload(
                            categoryLabel: l10n.t('tarihteBugunTitle'),
                            title: ev.title,
                            body: ev.reflection.isNotEmpty
                                ? '${ev.body}\n\n${l10n.t('tarihteBugunReflection')}: ${ev.reflection}'
                                : ev.body,
                            sourceRef: ev.source,
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: l10n.t('close'),
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.accentStart.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${l10n.t('tarihteBugunTitle')} · ${ev.category}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: tokens.accentStart,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (pool.length > 1)
                          Text(
                            '${currentIdx + 1} / ${pool.length}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: tokens.textSecondary,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      ev.title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 12),
                    NarrationPlayerBar(
                      itemId: ev.id,
                      category: 'tarihte_bugun',
                      title: ev.title,
                      compact: true,
                      margin: const EdgeInsets.only(bottom: 12),
                    ),
                    Text(
                      ev.body,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        height: 1.62,
                      ),
                    ),
                    if (ev.reflection.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: tokens.accentStart.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.lightbulb_outline_rounded,
                              size: 18,
                              color: tokens.accentStart,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.t('tarihteBugunReflection'),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: tokens.accentStart,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    ev.reflection,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      height: 1.48,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: tokens.surfaceElevated,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.t('tarihteBugunSource'),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: tokens.accentStart,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            ev.source,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    if (pool.length > 1) ...[
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                side: BorderSide.none,
                                backgroundColor: tokens.surfaceElevated,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                setSheetState(() {
                                  currentIdx =
                                      (currentIdx - 1 + pool.length) % pool.length;
                                });
                              },
                              icon: const Icon(Icons.chevron_left_rounded, size: 18),
                              label: Text(l10n.t('prev')),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                side: BorderSide.none,
                                backgroundColor: tokens.surfaceElevated,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                setSheetState(() {
                                  currentIdx = (currentIdx + 1) % pool.length;
                                });
                              },
                              icon: const Icon(Icons.chevron_right_rounded, size: 18),
                              label: Text(l10n.t('next')),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _loadDailyFeed() async {
    try {
      final RemoteSyncService sync = ref.read(remoteSyncServiceProvider);
      final Map<String, dynamic> feed =
          await sync.loadModuleJson(RemoteModuleKey.dailyFeed);
      if (!mounted) return;
      setState(() => _dailyFeed = feed);
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    _nowNotifier.dispose();
    _tearController.dispose();
    _spiritualPageController.dispose();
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

  Future<void> _tearDay(int delta) async {
    if (_isTearing) return;
    final int nextOffset = (_dayOffset + delta).clamp(-30, 30);
    if (nextOffset == _dayOffset) return;

    setState(() {
      _isTearing = true;
      _tearDirection = delta >= 0 ? 1 : -1;
    });
    unawaited(HapticFeedback.mediumImpact());
    unawaited(PlatformContentAudioService.playPaperTearSound());

    await _tearController.forward(from: 0);
    if (!mounted) return;
    setState(() {
      _dayOffset = nextOffset;
      _dragDx = 0.0;
    });
    _tearController.value = 0;
    if (mounted) {
      setState(() => _isTearing = false);
    }
  }

  void _returnToToday() {
    if (_dayOffset == 0 || _isTearing) return;
    HapticFeedback.lightImpact();
    setState(() {
      _dayOffset = 0;
      _dragDx = 0.0;
    });
  }

  String? _findTodayReligiousDay(DateTime now) {
    final DateTime today = DateTime(now.year, now.month, now.day);
    for (final ReligiousDayItem item in kDiyanetReligiousDays) {
      if (item.date.year == today.year &&
          item.date.month == today.month &&
          item.date.day == today.day) {
        return item.title;
      }
    }
    return null;
  }

  double _computePrayerProgress({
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
    final int totalSec = math.max(1, end.difference(start).inSeconds);
    final int elapsedSec = current.difference(start).inSeconds;
    return (elapsedSec / totalSec).clamp(0.06, 0.97);
  }

  String _formatDuration(Duration d) {
    final Duration safe = d.isNegative ? Duration.zero : d;
    final String hh = safe.inHours.toString().padLeft(2, '0');
    final String mm = (safe.inMinutes % 60).toString().padLeft(2, '0');
    final String ss = (safe.inSeconds % 60).toString().padLeft(2, '0');
    return '$hh:$mm:$ss';
  }

  /// Merkez büyük geri sayım DAİMA BUGÜNÜN aktif vaktine sabit kalır!
  /// Kullanıcı takvim yaprağını önceki/sonraki günlere yırttığında yalnızca alttaki
  /// 6 vakit şeridi yırtılan günün saatlerini gösterir.
  ({String subtitle, String display}) _buildCountdownDisplay({
    required DateTime now,
    required DailyPrayerTimes today,
    required DailyPrayerTimes? tomorrow,
    required NextPrayerInfo nextInfo,
    required bool isRamadan,
    required AppL10n l10n,
  }) {
    final String todayPrefix =
        _dayOffset != 0 ? '${l10n.t('vakitTodayPrefix')} · ' : '';

    if (isRamadan) {
      final DateTime fajr = today.dateTimeFor(PrayerName.fajr);
      final DateTime maghrib = today.dateTimeFor(PrayerName.maghrib);
      if (now.isAfter(fajr) && now.isBefore(maghrib)) {
        return (
          subtitle: '$todayPrefix${l10n.t('iftarCountdown')}',
          display: _formatDuration(maghrib.difference(now)),
        );
      }
      final DateTime nextFajr = now.isBefore(fajr)
          ? fajr
          : (tomorrow?.dateTimeFor(PrayerName.fajr) ??
              fajr.add(const Duration(days: 1)));
      return (
        subtitle: '$todayPrefix${l10n.t('sahurCountdown')}',
        display: _formatDuration(nextFajr.difference(now)),
      );
    }

    return (
      subtitle: '$todayPrefix${l10n.prayerCountdownTo(nextInfo.nextPrayer)}',
      display: nextInfo.formattedRemaining,
    );
  }

  String _buildViewedDayBadge(
    BuildContext context,
    DateTime viewedDate,
    AppL10n l10n,
  ) {
    final String shortDate = formatLocalizedDate(
      context,
      viewedDate,
      pattern: 'd MMMM',
    );
    if (_dayOffset == 1) {
      return '${l10n.t('vakitTomorrowLabel')} · $shortDate';
    }
    if (_dayOffset == -1) {
      return '${l10n.t('vakitYesterdayLabel')} · $shortDate';
    }
    final String rel = _dayOffset > 0
        ? l10n.daysLaterLabel(_dayOffset.abs())
        : l10n.daysAgoLabel(_dayOffset.abs());
    return '$rel · $shortDate';
  }

  List<_SpiritualSlideItem> _buildSpiritualSlides(
    DateTime viewedDate,
    AppLanguage lang,
    AppL10n l10n,
  ) {
    final int dayIndex =
        viewedDate.difference(DateTime(viewedDate.year, 1, 1)).inDays.abs();

    Map<String, dynamic>? pickFrom(String key) {
      final Object? raw = _dailyFeed[key];
      if (raw is List && raw.isNotEmpty) {
        final List<Map<String, dynamic>> items =
            raw.whereType<Map<String, dynamic>>().toList();
        if (items.isNotEmpty) return items[dayIndex % items.length];
      }
      return null;
    }

    final Map<String, dynamic>? ayet = pickFrom('ayetler');
    final Map<String, dynamic>? hadis = pickFrom('hadisler');
    final Map<String, dynamic>? dua = pickFrom('dualar');

    return <_SpiritualSlideItem>[
      _SpiritualSlideItem(
        tabIndex: 0,
        badge: l10n.t('spiritualTabAyet'),
        title: (ayet?['title'] ?? l10n.t('spiritualTabAyet')).toString(),
        arabic: (ayet?['arabic'] ??
                'فَإِنَّ مَعَ الْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ الْعُسْرِ يُسْرًا')
            .toString(),
        body: ayet != null
            ? RemoteSyncService.pickLocalized(ayet['body'], lang.code)
            : l10n.t('fallbackAyetBody'),
        sourceRef:
            (ayet?['source_ref'] ?? 'İnşirah Suresi, 94:5').toString(),
        reflection: l10n.t('spiritualAyetReflection'),
      ),
      _SpiritualSlideItem(
        tabIndex: 1,
        badge: l10n.t('spiritualTabHadis'),
        title: (hadis?['title'] ?? l10n.t('spiritualTabHadis')).toString(),
        arabic: (hadis?['arabic'] ??
                'إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ، وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى')
            .toString(),
        body: hadis != null
            ? RemoteSyncService.pickLocalized(hadis['body'], lang.code)
            : l10n.t('fallbackHadisBody'),
        sourceRef: (hadis?['source_ref'] ?? "Sahîh-i Buhârî, Bed'ü'l-Vahy, 1")
            .toString(),
        reflection: l10n.t('spiritualHadisReflection'),
      ),
      _SpiritualSlideItem(
        tabIndex: 2,
        badge: l10n.t('spiritualTabDua'),
        title: (dua?['title'] ?? l10n.t('spiritualTabDua')).toString(),
        arabic: (dua?['arabic'] ??
                'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ')
            .toString(),
        body: dua != null
            ? RemoteSyncService.pickLocalized(dua['body'], lang.code)
            : l10n.t('fallbackDuaBody'),
        sourceRef: (dua?['source_ref'] ?? 'Bakara Suresi, 2:201').toString(),
        reflection: l10n.t('spiritualDuaReflection'),
      ),
    ];
  }

  void _jumpToSpiritualTab(int index) {
    setState(() => _spiritualIndex = index);
    if (_spiritualPageController.hasClients) {
      _spiritualPageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _openSpiritualDetailSheet(_SpiritualSlideItem item, AppL10n l10n) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (BuildContext ctx) {
        return AppBottomSheetShell(
          key: const ValueKey<String>('vakit_spiritual_detail_sheet'),
          padding: const EdgeInsetsDirectional.fromSTEB(20, 10, 20, 24),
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
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: AppColors.primaryGradient,
                        ),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        item.badge,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppColors.cardSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Consumer(
                      builder: (BuildContext bCtx, WidgetRef bRef, _) {
                        final FavoriteItemType fType = item.tabIndex == 0
                            ? FavoriteItemType.ayet
                            : (item.tabIndex == 1
                                ? FavoriteItemType.hadis
                                : FavoriteItemType.dua);
                        final String favId =
                            'daily_${item.tabIndex}_${item.sourceRef.hashCode.abs()}';
                        final bool isSaved = bRef
                            .watch(favoritesControllerProvider)
                            .contains(favId, fType);
                        return IconButton(
                          key: const ValueKey<String>(
                            'spiritual_detail_bookmark_icon',
                          ),
                          tooltip: isSaved
                              ? l10n.t('libBookmarkedTooltip')
                              : l10n.t('libBookmarkTooltip'),
                          onPressed: () async {
                            HapticFeedback.selectionClick();
                            final String fullBody = item.arabic.trim().isNotEmpty
                                ? '${item.arabic.trim()}\n\n${item.body}'
                                : item.body;
                            final bool added = await bRef
                                .read(favoritesControllerProvider.notifier)
                                .toggleFavorite(
                                  itemId: favId,
                                  itemType: fType,
                                  title: item.title,
                                  body: fullBody,
                                  sourceRef: item.sourceRef,
                                );
                            if (!bCtx.mounted) return;
                            showAppSnackBar(
                              bCtx,
                              added
                                  ? l10n.t('ilmihalSavedToast')
                                  : l10n.t('ilmihalRemovedToast'),
                              isSuccess: added,
                            );
                          },
                          icon: Icon(
                            isSaved
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_outline_rounded,
                            color: isSaved
                                ? (isDark
                                    ? AppColors.sageHighlight
                                    : AppColors.aegeanPetrol)
                                : null,
                          ),
                        );
                      },
                    ),
                    QuickShareIconButton(
                      key: const ValueKey<String>(
                        'spiritual_detail_share_icon',
                      ),
                      size: 36,
                      iconSize: 18,
                      compact: true,
                      payload: QuickSharePayload(
                        categoryLabel: item.badge,
                        title: item.title,
                        body: item.body,
                        arabicText: item.arabic,
                        sourceRef: item.sourceRef,
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: l10n.t('close'),
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (item.arabic.trim().isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkSoftSurface
                          : AppColors.lightSoftSurface.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      item.arabic,
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: AppTheme.arabicScriptStyle(
                        fontSize: 23,
                        height: 1.9,
                        color: isDark ? AppColors.darkInkText : AppColors.inkText,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Text(
                  item.body,
                  textAlign: TextAlign.start,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.sourceRef,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: isDark
                        ? AppColors.sageHighlight
                        : AppColors.aegeanPetrol,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.nightGround.withValues(alpha: 0.55)
                        : AppColors.marbleScaffold,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.t('spiritualExplanationLabel'),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: isDark
                              ? AppColors.sageHighlight
                              : AppColors.aegeanPetrol,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item.reflection,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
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

  @override
  Widget build(BuildContext context) {
    final PrayerTimesState prayerState =
        ref.watch(prayerTimesControllerProvider);
    final GoodnessGardenState garden = ref.watch(goodnessGardenProvider);
    final AppAppearanceState appearance = ref.watch(appAppearanceProvider);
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
        final DateTime todayDate = DateTime(now.year, now.month, now.day);
        final DateTime viewedDate = todayDate.add(Duration(days: _dayOffset));
        final DateTime prevDate = viewedDate.subtract(const Duration(days: 1));
        final DateTime nextDate = viewedDate.add(const Duration(days: 1));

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

        final DailyPrayerTimes todayPrayer = upcoming.first;
        final DailyPrayerTimes? tomorrowPrayer =
            upcoming.length > 1 ? upcoming[1] : null;
        final DailyPrayerTimes viewedPrayer = _dayOffset == 0
            ? todayPrayer
            : (_dayOffset > 0 && _dayOffset < upcoming.length)
                ? upcoming[_dayOffset]
                : OfflinePrayerService.calculateDay(
                    cityName: prayerState.city.name,
                    latitude: prayerState.city.latitude,
                    longitude: prayerState.city.longitude,
                    date: viewedDate,
                    hijriOffsetDays: hijriOffset,
                  );

        final NextPrayerInfo nextInfo = calculateNextPrayerInfo(
          today: todayPrayer,
          now: now,
          tomorrow: tomorrowPrayer,
        );
        final HijriDateParts viewedHijri = OfflinePrayerService.gregorianToHijri(
          viewedDate,
          offsetDays: hijriOffset,
        );
        final HijriDateParts todayHijri = OfflinePrayerService.gregorianToHijri(
          now,
          offsetDays: hijriOffset,
        );

        final List<_SpiritualSlideItem> spiritualSlides =
            _buildSpiritualSlides(viewedDate, lang, l10n);

        final String todayKey = formatDateKey(now);
        final String? todayIntention = garden.activeIntentionOn(todayKey);
        final String gardenStatusText =
            (todayIntention != null && todayIntention.isNotEmpty)
                ? '${garden.oliveStage.stageNumber}/7 · $todayIntention'
                : '${garden.oliveStage.stageNumber}/7 · ${garden.oliveStage.localizedLabel(l10n)}';

        final String widgetSyncKey =
            '${prayerState.city.name}|${nextInfo.nextPrayer.name}|${todayPrayer.timeFor(nextInfo.nextPrayer)}|${todayHijri.day}|${lang.code}|${garden.oliveStage.stageNumber}|${todayIntention ?? ''}';
        if (_lastWidgetSyncKey != widgetSyncKey) {
          _lastWidgetSyncKey = widgetSyncKey;
          final _SpiritualSlideItem ayetSlide = spiritualSlides[0];
          final _SpiritualSlideItem hadisSlide = spiritualSlides[1];
          final _SpiritualSlideItem duaSlide = spiritualSlides[2];
          final TasbihSession? activeTasbih =
              ref.read(tasbihControllerProvider).activeSession;

          HomeWidgetService.syncPrayerWidgets(
            cityName: prayerState.city.name,
            nextPrayerName: l10n.prayerName(nextInfo.nextPrayer),
            nextPrayerTime: todayPrayer.timeFor(nextInfo.nextPrayer),
            hijriDate: todayHijri.formattedTurkish(),
            nextPrayerEpochMs:
                nextInfo.nextPrayerDateTime.millisecondsSinceEpoch,
            currentPrayerKey: nextInfo.currentPrayer.name,
            fajr: todayPrayer.timeFor(PrayerName.fajr),
            sunrise: todayPrayer.timeFor(PrayerName.sunrise),
            dhuhr: todayPrayer.timeFor(PrayerName.dhuhr),
            asr: todayPrayer.timeFor(PrayerName.asr),
            maghrib: todayPrayer.timeFor(PrayerName.maghrib),
            isha: todayPrayer.timeFor(PrayerName.isha),
            countdownLabel: l10n.t('widgetCountdownShort'),
            quranLabel: l10n.t('exploreQuran'),
            tasbihLabel: l10n.t('tabTasbih'),
          );
          HomeWidgetService.syncEditorialWidget(
            hisseTitle: l10n.t('widgetEditorialHisse'),
            hisseBody: duaSlide.body,
            hisseSource: duaSlide.sourceRef,
            ayetTitle: ayetSlide.badge,
            ayetBody: ayetSlide.body,
            ayetSource: ayetSlide.sourceRef,
            hadisTitle: hadisSlide.badge,
            hadisBody: hadisSlide.body,
            hadisSource: hadisSlide.sourceRef,
            cycleLabel: l10n.t('widgetCycleBtn'),
          );
          HomeWidgetService.syncTasbihAndGardenWidget(
            tasbihTitle: activeTasbih?.title ?? 'Sübhanallah',
            tasbihCount: activeTasbih?.currentCount ?? 0,
            tasbihTarget: activeTasbih?.targetCount ?? 33,
            gardenSummary:
                '${l10n.t('goodnessGardenCardTitle')} · $gardenStatusText',
            tapHint: l10n.t('widgetTapPlusOne'),
          );
        }

        final bool isRamadan =
            todayHijri.isRamadan || (remoteConfig?.ramadanModeOverride ?? false);
        final double intervalProgress = _computePrayerProgress(
          now: now,
          today: todayPrayer,
          nextInfo: nextInfo,
        );

        final String greeting = l10n.buildLiveGreeting(
          now: now,
          displayName: displayName,
          currentPrayer: nextInfo.currentPrayer,
          specialReligiousDayTitle: _findTodayReligiousDay(now),
        );

        final String headerGregorian = formatLocalizedDate(
          context,
          viewedDate,
          pattern: 'd MMMM EEEE',
        );
        final String hijriShort = viewedHijri.formattedShortTurkish();
        final String prevShortLabel = formatLocalizedShortDay(context, prevDate);
        final String nextShortLabel = formatLocalizedShortDay(context, nextDate);
        final String viewedDayBadge = _dayOffset == 0
            ? ''
            : _buildViewedDayBadge(context, viewedDate, l10n);

        final ({String subtitle, String display}) countdown =
            _buildCountdownDisplay(
          now: now,
          today: todayPrayer,
          tomorrow: tomorrowPrayer,
          nextInfo: nextInfo,
          isRamadan: isRamadan,
          l10n: l10n,
        );

        final _TarihteBugunEvent todayHistoryEvent =
            _pickTarihteBugun(viewedDate);

        return AmbientGeometricBackdrop(
          key: const ValueKey<String>('vakit_ambient_backdrop'),
          patternOpacity: isDark ? 0.052 : 0.046,
          child: SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              key: const ValueKey<String>('home_vakit_screen'),
              padding: const EdgeInsets.only(top: 10, bottom: 132),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── 1. ÜST BAR: Şehir Çipi + Karşılama + Bildirim & Ayarlar ──
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.pageHorizontalPadding,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppTactileScale(
                                key: const ValueKey<String>('vakit_city_button'),
                                borderRadius: 99,
                                pressedScale: 0.95,
                                onTap: () => _openCityPicker(prayerState.city),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppColors.darkSoftSurface
                                            .withValues(alpha: 0.85)
                                        : AppColors.lightSoftSurface
                                            .withValues(alpha: 0.92),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          prayerState.city.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: isDark
                                                ? AppColors.mistWhite
                                                : AppColors.aegeanPetrol,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 14,
                                        color: isDark
                                            ? AppColors.sageHighlight
                                            : AppColors.sagePrimary,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                greeting,
                                key: const ValueKey<String>(
                                  'live_greeting_text',
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: lang.isRtl ? 0 : -0.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        _FrostedCircleAction(
                          key: const ValueKey<String>('quick_action_notes'),
                          tooltip: l10n.t('vakitNotesTooltip'),
                          icon: PremiumIconId.notlar,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const BesmeleDefteriScreen(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 7),
                        _FrostedCircleAction(
                          key: const ValueKey<String>(
                            'quick_action_notifications',
                          ),
                          tooltip: l10n.t('worshipAlarmsTitle'),
                          icon: PremiumIconId.bildirim,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => Scaffold(
                                  appBar: AppBar(
                                    title: Text(l10n.t('worshipAlarmsTitle')),
                                  ),
                                  body: const SafeArea(child: AlarmHubScreen()),
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 7),
                        _FrostedCircleAction(
                          key: const ValueKey<String>('quick_action_settings'),
                          tooltip: l10n.t('settingsTitle'),
                          icon: PremiumIconId.ayarlar,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const SettingsScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── 2. YIRTILABİLİR TAKVİM YAPRAĞI KARTI ──
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.pageHorizontalPadding,
                    ),
                    child: GestureDetector(
                      key: const ValueKey<String>('vakit_tear_gesture'),
                      onHorizontalDragUpdate: (DragUpdateDetails details) {
                        if (_isTearing) return;
                        setState(() {
                          _dragDx = (_dragDx + details.delta.dx).clamp(-110, 110);
                        });
                      },
                      onHorizontalDragEnd: (DragEndDetails details) {
                        if (_isTearing) return;
                        final double vel = details.primaryVelocity ?? 0;
                        if (_dragDx <= -48 || vel <= -360) {
                          _tearDay(1);
                        } else if (_dragDx >= 48 || vel >= 360) {
                          _tearDay(-1);
                        } else {
                          setState(() => _dragDx = 0);
                        }
                      },
                      child: AnimatedBuilder(
                        animation: _tearController,
                        builder: (BuildContext context, Widget? child) {
                          final double t =
                              Curves.easeInCubic.transform(_tearController.value);
                          final double shiftX =
                              _dragDx * 0.45 - (_tearDirection * t * 140);
                          final double tilt =
                              (shiftX / 1600.0).clamp(-0.08, 0.08);
                          final double opacity = (1.0 - t * 0.72).clamp(0.28, 1.0);
                          return Transform.translate(
                            offset: Offset(shiftX, t * 14),
                            child: Transform.rotate(
                              angle: tilt,
                              alignment: Alignment.topCenter,
                              child: Opacity(opacity: opacity, child: child),
                            ),
                          );
                        },
                        child: _TearOffVakitLeafCard(
                          key: const ValueKey<String>('vakit_hero_card'),
                          headerDateLabel: '$headerGregorian · $hijriShort',
                          intervalProgress: intervalProgress,
                          dayOffset: _dayOffset,
                          viewedDayBadge: viewedDayBadge,
                          countdownSubtitle: countdown.subtitle,
                          countdownDisplay: countdown.display,
                          viewedPrayer: viewedPrayer,
                          activePrayer: _dayOffset == 0
                              ? nextInfo.nextPrayer
                              : null,
                          prevShortLabel: prevShortLabel,
                          nextShortLabel: nextShortLabel,
                          tarihteBugunEvent: todayHistoryEvent,
                          appearance: appearance,
                          l10n: l10n,
                          onTapPrevDay: () => _tearDay(-1),
                          onTapNextDay: () => _tearDay(1),
                          onTapBackToday: _returnToToday,
                          onTapAa: () => showVakitAppearanceSheet(context),
                          onTapTarihteBugun: () =>
                              _openTarihteBugunSheet(todayHistoryEvent, l10n),
                          onTapDateRow: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const DaysAndCalendarScreen(
                                  initialSection: 0,
                                ),
                              ),
                            );
                          },
                          onTapCountdownOrPrayer: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => Scaffold(
                                  appBar: AppBar(
                                    title: Text(l10n.t('worshipAlarmsTitle')),
                                  ),
                                  body: const SafeArea(child: AlarmHubScreen()),
                                ),
                              ),
                            );
                          },
                          onLongPressCountdown: () => _openSukunetMode(
                            todayPrayer,
                            nextInfo,
                            prayerState.city.name,
                            l10n,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── 3. 5'Lİ HIZLI ERİŞİM ŞERİDİ ──
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.pageHorizontalPadding,
                    ),
                    child: Row(
                      key: const ValueKey<String>('vakit_quick_access_row'),
                      children: [
                        Expanded(
                          child: _QuickAccessTile(
                            key: const ValueKey<String>('vakit_quick_quran'),
                            icon: PremiumIconId.kuran,
                            label: l10n.t('quickAccessQuran'),
                            onTap: widget.onOpenQuran,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _QuickAccessTile(
                            key: const ValueKey<String>('vakit_quick_tasbih'),
                            icon: PremiumIconId.tesbih,
                            label: l10n.t('quickAccessTasbih'),
                            onTap: widget.onOpenTasbih,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _QuickAccessTile(
                            key: const ValueKey<String>('vakit_quick_mosques'),
                            icon: PremiumIconId.camiler,
                            label: l10n.t('quickAccessMosques'),
                            onTap: () {
                              if (widget.onOpenMosques != null) {
                                widget.onOpenMosques!();
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _QuickAccessTile(
                            key: const ValueKey<String>('vakit_quick_imsakiye'),
                            icon: PremiumIconId.imsakiye,
                            label: l10n.t('quickAccessImsakiye'),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const MonthlyImsakiyeScreen(),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _QuickAccessTile(
                            key: const ValueKey<String>('vakit_quick_kissa'),
                            icon: PremiumIconId.kissalar,
                            label: l10n.t('quickAccessKissa'),
                            onTap: widget.onOpenKissa,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── 4. KAYDIRMALI `Ayet · Hadis · Dua` KARTI (viewportFraction: 0.90) ──
                  SizedBox(
                    height: 186,
                    child: PageView.builder(
                      key: const ValueKey<String>('vakit_spiritual_pageview'),
                      controller: _spiritualPageController,
                      padEnds: false,
                      itemCount: spiritualSlides.length,
                      onPageChanged: (int idx) {
                        setState(() => _spiritualIndex = idx);
                      },
                      itemBuilder: (BuildContext context, int idx) {
                        final _SpiritualSlideItem slide = spiritualSlides[idx];
                        return Padding(
                          padding: EdgeInsetsDirectional.only(
                            start: idx == 0 ? AppTheme.pageHorizontalPadding : 6,
                            end: idx == spiritualSlides.length - 1
                                ? AppTheme.pageHorizontalPadding
                                : 6,
                            top: 2,
                            bottom: 8,
                          ),
                          child: _SpiritualCarouselCard(
                            key: ValueKey<String>('vakit_spiritual_card_$idx'),
                            item: slide,
                            activeIndex: _spiritualIndex,
                            l10n: l10n,
                            onSelectTab: _jumpToSpiritualTab,
                            onTapCard: () =>
                                _openSpiritualDetailSheet(slide, l10n),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),

                  // ── 5. 2'Lİ BENTO SATIRI: Cuma Mesajları + İyilik Bahçesi ──
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.pageHorizontalPadding,
                    ),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Sol: Adaçayı-Mavi Gradientli Cuma Mesajları Kartı
                          Expanded(
                            child: AppTactileScale(
                              key: const ValueKey<String>(
                                'vakit_friday_messages_card',
                              ),
                              borderRadius: 22,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        const FridayMessagesScreen(),
                                  ),
                                );
                              },
                              child: Container(
                                constraints: const BoxConstraints(minHeight: 138),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: AlignmentDirectional.topStart,
                                    end: AlignmentDirectional.bottomEnd,
                                    colors: AppColors.primaryGradient,
                                  ),
                                  borderRadius: BorderRadius.circular(22),
                                  boxShadow: AppShadows.softCard(brightness),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(22),
                                  child: Stack(
                                    children: [
                                      const Positioned.fill(
                                        child: IgnorePointer(
                                          child: CustomPaint(
                                            painter: CornerGirihPainter(
                                              color: AppColors.mistWhite,
                                              opacity: 0.11,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    l10n.t('fridayMessagesTitle'),
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: theme
                                                        .textTheme.titleLarge
                                                        ?.copyWith(
                                                      color: AppColors
                                                          .cardSurface,
                                                      height: 1.2,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                const PremiumIcon(
                                                  PremiumIconId.cumaKartlari,
                                                  size: 28,
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 12),
                                            Text(
                                              l10n.t('fridayBentoSubtitle'),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.labelMedium
                                                  ?.copyWith(
                                                color: AppColors.mistWhite
                                                    .withValues(alpha: 0.90),
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),

                          // Sağ: İyilik Bahçesi Kartı (Komşu kart ton & motif ayrımı ile)
                          Expanded(
                            child: AppStandardCard(
                              key: const ValueKey<String>(
                                'vakit_goodness_card',
                              ),
                              surfaceVariant: 1,
                              showCornerMotif: true,
                              borderRadius: 22,
                              padding: const EdgeInsets.all(16),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        const GoodnessGardenScreen(),
                                  ),
                                );
                              },
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(minHeight: 106),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            l10n.goodnessGardenTitle(
                                              displayName,
                                            ),
                                            key: const ValueKey<String>(
                                              'vakit_goodness_title',
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
                                              height: 1.22,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        const PremiumIcon(
                                          PremiumIconId.iyilikBahcesi,
                                          size: 28,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      gardenStatusText,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                        color: isDark
                                            ? AppColors.darkMutedText
                                            : AppColors.lightMutedText,
                                        fontFeatures: AppTheme.tabularFigures,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FrostedCircleAction extends StatelessWidget {
  const _FrostedCircleAction({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final PremiumIconId icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Brightness brightness = Theme.of(context).brightness;
    final AppColorTokens tokens = AppColorTokens.of(context);
    return Tooltip(
      message: tooltip,
      child: AppTactileScale(
        onTap: onTap,
        borderRadius: 99,
        pressedScale: 0.92,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: tokens.surface.withValues(
              alpha: brightness == Brightness.dark ? 0.88 : 0.94,
            ),
            boxShadow: AppShadows.softCard(brightness),
          ),
          alignment: Alignment.center,
          child: PremiumIcon(icon, size: 26),
        ),
      ),
    );
  }
}

/// 5 şık Takvim Yaprağı stili destekli yırtılabilir takvim yaprağı kartı:
/// 1) Klasik Duvar Takvimi · 2) Akışkan Cam · 3) Selçuklu Mimari
/// 4) Gece Sükûneti · 5) Minimalist Editoryal
/// + Sabit bugün geri sayımı, yırtılan gün 6 vakit rozeti ve "İslam Tarihinde Bugün" bilgi şeridi.
class _TearOffVakitLeafCard extends StatelessWidget {
  const _TearOffVakitLeafCard({
    super.key,
    required this.headerDateLabel,
    required this.intervalProgress,
    required this.dayOffset,
    required this.viewedDayBadge,
    required this.countdownSubtitle,
    required this.countdownDisplay,
    required this.viewedPrayer,
    required this.activePrayer,
    required this.prevShortLabel,
    required this.nextShortLabel,
    required this.tarihteBugunEvent,
    required this.appearance,
    required this.l10n,
    required this.onTapPrevDay,
    required this.onTapNextDay,
    required this.onTapBackToday,
    required this.onTapAa,
    required this.onTapTarihteBugun,
    required this.onTapDateRow,
    required this.onTapCountdownOrPrayer,
    required this.onLongPressCountdown,
  });

  final String headerDateLabel;
  final double intervalProgress;
  final int dayOffset;
  final String viewedDayBadge;
  final String countdownSubtitle;
  final String countdownDisplay;
  final DailyPrayerTimes viewedPrayer;
  final PrayerName? activePrayer;
  final String prevShortLabel;
  final String nextShortLabel;
  final _TarihteBugunEvent tarihteBugunEvent;
  final AppAppearanceState appearance;
  final AppL10n l10n;
  final VoidCallback onTapPrevDay;
  final VoidCallback onTapNextDay;
  final VoidCallback onTapBackToday;
  final VoidCallback onTapAa;
  final VoidCallback onTapTarihteBugun;
  final VoidCallback onTapDateRow;
  final VoidCallback onTapCountdownOrPrayer;
  final VoidCallback onLongPressCountdown;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;
    final AppColorTokens baseTokens = AppColorTokens.of(context);
    final VakitCardSurface style = appearance.cardSurface;
    final String? surfaceAsset = AppVisualKit.calendarSurfaceAsset(style);
    final bool forceNightStyle = style == VakitCardSurface.nightSerenity ||
        style == VakitCardSurface.seljukArch;
    final bool forceLightPaper = style == VakitCardSurface.classicWall;

    // 4 özel .webp Takvim yüzeyi için yüksek kontrastlı WCAG AA token eşleşmesi
    final AppColorTokens tokens = forceNightStyle
        ? baseTokens.copyWith(
            surface: const Color(0xFF131D27),
            surfaceElevated: const Color(0xFF1D2C3B),
            textPrimary: const Color(0xFFF0F4F7),
            textSecondary: const Color(0xFFA8BCC9),
            onAccent: const Color(0xFFFAFBFA),
          )
        : (forceLightPaper
            ? baseTokens.copyWith(
                surface: const Color(0xFFFAF8F3),
                surfaceElevated: const Color(0xFFECEAE2),
                textPrimary: const Color(0xFF1E2A2E),
                textSecondary: const Color(0xFF536368),
                onAccent: const Color(0xFFFAFBFA),
              )
            : baseTokens);

    final Color cardBg = switch (style) {
      VakitCardSurface.classicWall => isDark
          ? const Color(0xFF1B1F22)
          : const Color(0xFFFAF8F3),
      VakitCardSurface.nightSerenity => const Color(0xFF131D27),
      VakitCardSurface.seljukArch => tokens.surface,
      VakitCardSurface.cleanMatte => tokens.surface,
      VakitCardSurface.softGradientGlass => tokens.surface,
    };

    final Color headerBg = switch (style) {
      VakitCardSurface.classicWall => isDark
          ? const Color(0xFF22282B)
          : const Color(0xFFF1ECE1),
      VakitCardSurface.nightSerenity => const Color(0xFF192735),
      VakitCardSurface.seljukArch => Color.lerp(
            tokens.surface,
            tokens.accentStart,
            isDark ? 0.16 : 0.10,
          ) ??
          tokens.surfaceElevated,
      VakitCardSurface.cleanMatte => tokens.surface,
      VakitCardSurface.softGradientGlass => Color.lerp(
            tokens.surface,
            tokens.surfaceElevated,
            isDark ? 0.58 : 0.68,
          ) ??
          tokens.surfaceElevated,
    };

    final Color notchColor = baseTokens.bg;
    final Gradient? cardGradient = switch (style) {
      VakitCardSurface.softGradientGlass => LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: <Color>[
            Color.lerp(tokens.surface, tokens.mistStart, isDark ? 0.24 : 0.36) ??
                tokens.surface,
            tokens.surface,
            Color.lerp(tokens.surface, tokens.mistEnd, isDark ? 0.20 : 0.28) ??
                tokens.surface,
          ],
        ),
      VakitCardSurface.nightSerenity => const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: <Color>[
            Color(0xFF111B26),
            Color(0xFF162433),
            Color(0xFF1D2F40),
          ],
        ),
      VakitCardSurface.classicWall => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const <Color>[Color(0xFF1C2124), Color(0xFF161B1E)]
              : const <Color>[Color(0xFFFCFBF7), Color(0xFFF4F0E6)],
        ),
      VakitCardSurface.seljukArch => LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: <Color>[
            tokens.surface,
            Color.lerp(tokens.surface, tokens.surfaceElevated, 0.45) ??
                tokens.surface,
          ],
        ),
      VakitCardSurface.cleanMatte => null,
    };

    final FontWeight clockWeight =
        appearance.clockBold ? FontWeight.w800 : FontWeight.w500;
    final FontWeight timeWeight =
        appearance.clockBold ? FontWeight.w700 : FontWeight.w500;

    return Container(
      decoration: BoxDecoration(
        color: cardGradient == null ? cardBg : null,
        gradient: cardGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppShadows.heroCard(brightness),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // 4 özgün .webp Takvim Yaprağı yüzeyi (Akışkan Cam, Selçuklu, Klasik Kâğıt, Gece Sükûneti)
            if (surfaceAsset != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: Opacity(
                    opacity: style == VakitCardSurface.softGradientGlass
                        ? (isDark ? 0.28 : 0.16)
                        : (forceNightStyle ? 0.88 : 0.92),
                    child: Image.asset(
                      surfaceAsset,
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.medium,
                      gaplessPlayback: true,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            // İnce üst ışık parlaklığı (Akışkan Cam & Minimalist Editoryal)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 1.6,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: <Color>[
                        Colors.transparent,
                        Colors.white.withValues(
                          alpha: forceNightStyle || isDark ? 0.14 : 0.72,
                        ),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (style == VakitCardSurface.seljukArch)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: CornerGirihPainter(
                      color: tokens.accentStart,
                      opacity: isDark ? 0.085 : 0.068,
                      showBottomLeft: true,
                    ),
                  ),
                ),
              ),
            if (style == VakitCardSurface.nightSerenity)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _NightSerenityShimmerPainter(
                      color: const Color(0xFFC8E3DF),
                    ),
                  ),
                ),
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1) Üst tırtıklı yırtma çizgisi + Tarih başlık bandı (dokununca 2 sekmeli Haftalık/Özel Günler) + Aa
                Container(
                  color: headerBg.withValues(
                    alpha: style == VakitCardSurface.softGradientGlass
                        ? 0.72
                        : 0.96,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: style == VakitCardSurface.classicWall ? 12 : 8,
                        child: CustomPaint(
                          key: const ValueKey<String>('vakit_leaf_perforation'),
                          painter: _TopPerforationPainter(
                            notchColor: notchColor,
                            binderHoles: style == VakitCardSurface.classicWall,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          10,
                          4,
                          12,
                          10,
                        ),
                        child: Row(
                          children: [
                            _MiniChevronBtn(
                              key: const ValueKey<String>('vakit_prev_day_btn'),
                              icon: Icons.chevron_left_rounded,
                              color: tokens.textSecondary,
                              onTap: onTapPrevDay,
                            ),
                            Expanded(
                              child: Tooltip(
                                message: l10n.t('vakitTapForCalendarHint'),
                                child: AppTactileScale(
                                  key: const ValueKey<String>(
                                    'vakit_leaf_date_tap',
                                  ),
                                  borderRadius: 10,
                                  pressedScale: 0.97,
                                  onTap: onTapDateRow,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 3,
                                      horizontal: 4,
                                    ),
                                    child: Text(
                                      headerDateLabel,
                                      key: const ValueKey<String>(
                                        'vakit_leaf_date_text',
                                      ),
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                        color: tokens.textPrimary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            _MiniChevronBtn(
                              key: const ValueKey<String>('vakit_next_day_btn'),
                              icon: Icons.chevron_right_rounded,
                              color: tokens.textSecondary,
                              onTap: onTapNextDay,
                            ),
                            const SizedBox(width: 4),
                            AppTactileScale(
                              key: const ValueKey<String>('vakit_aa_button'),
                              borderRadius: 10,
                              pressedScale: 0.92,
                              onTap: onTapAa,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens.surfaceElevated,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'Aa',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: tokens.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // 2) 2px Vakit İlerleme Çizgisi
                SizedBox(
                  height: 2.5,
                  child: LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints c) {
                      return Stack(
                        children: [
                          ColoredBox(
                            color: tokens.surfaceElevated,
                            child: const SizedBox.expand(),
                          ),
                          Container(
                            width: (c.maxWidth * intervalProgress)
                                .clamp(0.0, c.maxWidth),
                            decoration: BoxDecoration(
                              gradient: tokens.primaryLinearGradient,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),

                // 3) Merkez Geri Sayım — DAİMA BUGÜNÜN AKTİF VAKTİNE SABİT!
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    style == VakitCardSurface.cleanMatte ? 18 : 13,
                    16,
                    style == VakitCardSurface.cleanMatte ? 16 : 11,
                  ),
                  child: Tooltip(
                    message: l10n.t('vakitTapForAlarmsHint'),
                    child: GestureDetector(
                      onLongPress: onLongPressCountdown,
                      child: AppTactileScale(
                        key: const ValueKey<String>('vakit_sukunet_button'),
                        borderRadius: 16,
                        pressedScale: 0.985,
                        onTap: onTapCountdownOrPrayer,
                        child: LayoutBuilder(
                          builder: (BuildContext context, BoxConstraints box) {
                            return _buildStyledCountdown(
                              context: context,
                              theme: theme,
                              tokens: tokens,
                              maxWidth: box.maxWidth,
                              clockWeight: clockWeight,
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),

                // 4) Farklı güne yırtılınca alttaki 6 vakit için net tarih rozeti + `Bugüne Dön` çipi
                if (dayOffset != 0)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Container(
                          key: const ValueKey<String>('vakit_viewed_day_badge'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.surfaceElevated,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            viewedDayBadge,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        AppTactileScale(
                          key: const ValueKey<String>(
                            'vakit_back_to_today_chip',
                          ),
                          borderRadius: 99,
                          onTap: onTapBackToday,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 4.5,
                            ),
                            decoration: BoxDecoration(
                              gradient: tokens.primaryLinearGradient,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.today_rounded,
                                  size: 13,
                                  color: tokens.onAccent,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  l10n.t('backToToday'),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: tokens.onAccent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // 5) 6 Namaz Vakti (yırtılan / seçili günün vakitleri; `Dev` -> 3×2 ızgara)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: appearance.clockSize.useThreeByTwoGrid
                      ? Column(
                          key: const ValueKey<String>('vakit_prayers_grid_3x2'),
                          children: [
                            Row(
                              children: [
                                for (final PrayerName p in const <PrayerName>[
                                  PrayerName.fajr,
                                  PrayerName.sunrise,
                                  PrayerName.dhuhr,
                                ])
                                  Expanded(
                                    child: _PrayerTimeCell(
                                      prayer: p,
                                      label: l10n.prayerName(p),
                                      time: viewedPrayer.timeFor(p),
                                      isActive: p == activePrayer,
                                      tokens: tokens,
                                      nameSize: appearance
                                          .clockSize.prayerNameFontSize,
                                      timeSize: appearance
                                          .clockSize.prayerTimeFontSize,
                                      timeWeight: timeWeight,
                                      compact: false,
                                      onTap: onTapCountdownOrPrayer,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                for (final PrayerName p in const <PrayerName>[
                                  PrayerName.asr,
                                  PrayerName.maghrib,
                                  PrayerName.isha,
                                ])
                                  Expanded(
                                    child: _PrayerTimeCell(
                                      prayer: p,
                                      label: l10n.prayerName(p),
                                      time: viewedPrayer.timeFor(p),
                                      isActive: p == activePrayer,
                                      tokens: tokens,
                                      nameSize: appearance
                                          .clockSize.prayerNameFontSize,
                                      timeSize: appearance
                                          .clockSize.prayerTimeFontSize,
                                      timeWeight: timeWeight,
                                      compact: false,
                                      onTap: onTapCountdownOrPrayer,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        )
                      : Row(
                          key: const ValueKey<String>('vakit_prayers_row_6'),
                          children: [
                            for (final PrayerName p in PrayerName.values)
                              Expanded(
                                child: _PrayerTimeCell(
                                  prayer: p,
                                  label: l10n.prayerName(p),
                                  time: viewedPrayer.timeFor(p),
                                  isActive: p == activePrayer,
                                  tokens: tokens,
                                  nameSize:
                                      appearance.clockSize.prayerNameFontSize,
                                  timeSize:
                                      appearance.clockSize.prayerTimeFontSize,
                                  timeWeight: timeWeight,
                                  compact: true,
                                  onTap: onTapCountdownOrPrayer,
                                ),
                              ),
                          ],
                        ),
                ),

                // 6) Alt kıvrık köşeler (`5 Ara` / `7 Ara`)
                const SizedBox(height: 6),
                SizedBox(
                  key: const ValueKey<String>('vakit_leaf_corners_strip'),
                  height: 36,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _CurledDayCornerButton(
                        key: const ValueKey<String>('vakit_prev_day_curl'),
                        label: prevShortLabel,
                        isEndCorner: false,
                        onTap: onTapPrevDay,
                      ),
                      _CurledDayCornerButton(
                        key: const ValueKey<String>('vakit_next_day_curl'),
                        label: nextShortLabel,
                        isEndCorner: true,
                        onTap: onTapNextDay,
                      ),
                    ],
                  ),
                ),

                // 7) Takvim Yaprağı En Altı: "Tarihte Bugün · Bugün Ne Oldu?" zarif bilgi kutusu
                AppTactileScale(
                  key: const ValueKey<String>('vakit_tarihte_bugun_bar'),
                  borderRadius: 0,
                  pressedScale: 0.99,
                  onTap: onTapTarihteBugun,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.surfaceElevated.withValues(
                        alpha: forceNightStyle || isDark ? 0.72 : 0.62,
                      ),
                    ),
                    child: Row(
                      children: [
                        const PremiumIcon(
                          PremiumIconId.tarihteBugun,
                          size: 28,
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            gradient: tokens.primaryLinearGradient,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${tarihteBugunEvent.gregorianYear}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 10.5,
                              color: tokens.onAccent,
                              fontWeight: FontWeight.w800,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                l10n.t('tarihteBugunLabel'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontSize: 10,
                                  color: tokens.accentStart,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                tarihteBugunEvent.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: tokens.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: tokens.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubtitleRow(ThemeData theme, AppColorTokens tokens) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            countdownSubtitle,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 5),
        Icon(
          Icons.notifications_active_outlined,
          size: 13.5,
          color: tokens.accentStart.withValues(alpha: 0.82),
        ),
      ],
    );
  }

  Widget _buildStyledCountdown({
    required BuildContext context,
    required ThemeData theme,
    required AppColorTokens tokens,
    required double maxWidth,
    required FontWeight clockWeight,
  }) {
    final double baseFont = appearance.clockSize.countdownFontSize;
    switch (appearance.clockStyle) {
      case VakitClockStyle.classicBold:
        return Column(
          key: const ValueKey<String>('clock_style_classic_bold'),
          children: [
            _buildSubtitleRow(theme, tokens),
            const SizedBox(height: 2),
            SizedBox(
              width: maxWidth,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  countdownDisplay,
                  key: const ValueKey<String>('vakit_hero_countdown'),
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontFamily: AppTheme.bodyFontFamily,
                    fontSize: baseFont,
                    fontWeight: clockWeight,
                    letterSpacing: -1.1,
                    height: 1.12,
                    color: tokens.textPrimary,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
            ),
          ],
        );

      case VakitClockStyle.slimElegant:
        return Column(
          key: const ValueKey<String>('clock_style_slim_elegant'),
          children: [
            _buildSubtitleRow(theme, tokens),
            const SizedBox(height: 4),
            SizedBox(
              width: maxWidth,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  countdownDisplay,
                  key: const ValueKey<String>('vakit_hero_countdown'),
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontFamily: AppTheme.bodyFontFamily,
                    fontSize: baseFont + 2,
                    fontWeight:
                        appearance.clockBold ? FontWeight.w400 : FontWeight.w300,
                    letterSpacing: 2.2,
                    height: 1.10,
                    color: tokens.textPrimary,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
            Container(
              width: 44,
              height: 2,
              decoration: BoxDecoration(
                gradient: tokens.primaryLinearGradient,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ],
        );

      case VakitClockStyle.digitalBlock:
        final List<String> parts = countdownDisplay.contains(':')
            ? countdownDisplay.split(':')
            : <String>[countdownDisplay];
        return Column(
          key: const ValueKey<String>('clock_style_digital_block'),
          children: [
            _buildSubtitleRow(theme, tokens),
            const SizedBox(height: 8),
            SizedBox(
              width: maxWidth,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  key: const ValueKey<String>('vakit_hero_countdown'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = 0; i < parts.length; i++) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.surfaceElevated,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          parts[i],
                          style: theme.textTheme.displaySmall?.copyWith(
                            fontFamily: AppTheme.bodyFontFamily,
                            fontSize: (baseFont * 0.78).clamp(24.0, 42.0),
                            fontWeight: clockWeight,
                            color: tokens.textPrimary,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ),
                      if (i < parts.length - 1)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: Text(
                            ':',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              color: tokens.accentStart,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );

      case VakitClockStyle.circularRing:
        final double ringSize =
            (baseFont * 3.1).clamp(112.0, math.min(164.0, maxWidth * 0.78));
        return Column(
          key: const ValueKey<String>('clock_style_circular_ring'),
          children: [
            SizedBox(
              width: ringSize,
              height: ringSize,
              child: CustomPaint(
                painter: _CountdownRingPainter(
                  progress: intervalProgress,
                  trackColor: tokens.surfaceElevated,
                  startColor: tokens.accentStart,
                  endColor: tokens.accentEnd,
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildSubtitleRow(theme, tokens),
                        const SizedBox(height: 3),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            countdownDisplay,
                            key: const ValueKey<String>('vakit_hero_countdown'),
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontFamily: AppTheme.bodyFontFamily,
                              fontSize: (baseFont * 0.62).clamp(20.0, 32.0),
                              fontWeight: clockWeight,
                              color: tokens.textPrimary,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );

      case VakitClockStyle.minimalLarge:
        return Column(
          key: const ValueKey<String>('clock_style_minimal_large'),
          children: [
            SizedBox(
              width: maxWidth,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  countdownDisplay,
                  key: const ValueKey<String>('vakit_hero_countdown'),
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontFamily: AppTheme.bodyFontFamily,
                    fontSize: baseFont + 8,
                    fontWeight:
                        appearance.clockBold ? FontWeight.w900 : FontWeight.w600,
                    letterSpacing: -1.8,
                    height: 1.04,
                    color: tokens.textPrimary,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            _buildSubtitleRow(theme, tokens),
          ],
        );
    }
  }
}

class _CountdownRingPainter extends CustomPainter {
  const _CountdownRingPainter({
    required this.progress,
    required this.trackColor,
    required this.startColor,
    required this.endColor,
  });

  final double progress;
  final Color trackColor;
  final Color startColor;
  final Color endColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = math.min(size.width, size.height) / 2 - 5;
    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5,
    );

    final double sweep = (progress.clamp(0.05, 1.0)) * 2 * math.pi;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..shader = LinearGradient(
          colors: <Color>[startColor, endColor],
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _CountdownRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.startColor != startColor ||
        oldDelegate.endColor != endColor;
  }
}

class _MiniChevronBtn extends StatelessWidget {
  const _MiniChevronBtn({
    super.key,
    required this.icon,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return AppTactileScale(
      onTap: onTap,
      borderRadius: 10,
      pressedScale: 0.88,
      child: SizedBox(
        width: 30,
        height: 30,
        child: Icon(
          icon,
          size: 19,
          color: color ??
              (isDark ? AppColors.darkMutedText : AppColors.lightMutedText),
        ),
      ),
    );
  }
}

class _PrayerTimeCell extends StatelessWidget {
  const _PrayerTimeCell({
    required this.prayer,
    required this.label,
    required this.time,
    required this.isActive,
    required this.tokens,
    required this.nameSize,
    required this.timeSize,
    required this.timeWeight,
    required this.compact,
    required this.onTap,
  });

  final PrayerName prayer;
  final String label;
  final String time;
  final bool isActive;
  final AppColorTokens tokens;
  final double nameSize;
  final double timeSize;
  final FontWeight timeWeight;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return AppTactileScale(
      key: ValueKey<String>('hero_prayer_${prayer.name}'),
      borderRadius: 13,
      pressedScale: 0.94,
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: compact ? 1.5 : 4),
        padding: EdgeInsets.symmetric(
          vertical: compact ? 8 : 10,
          horizontal: compact ? 2 : 6,
        ),
        decoration: BoxDecoration(
          gradient: isActive ? tokens.primaryLinearGradient : null,
          color: isActive
              ? null
              : (!compact
                  ? tokens.surfaceElevated.withValues(alpha: 0.65)
                  : Colors.transparent),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: nameSize,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  color: isActive
                      ? tokens.onAccent.withValues(alpha: 0.92)
                      : tokens.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                time,
                maxLines: 1,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontSize: timeSize,
                  fontWeight: isActive ? FontWeight.w800 : timeWeight,
                  color: isActive ? tokens.onAccent : tokens.textPrimary,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurledDayCornerButton extends StatelessWidget {
  const _CurledDayCornerButton({
    super.key,
    required this.label,
    required this.isEndCorner,
    required this.onTap,
  });

  final String label;
  final bool isEndCorner;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    return AppTactileScale(
      onTap: onTap,
      borderRadius: 12,
      pressedScale: 0.94,
      child: SizedBox(
        width: 74,
        height: 36,
        child: CustomPaint(
          painter: _CurledCornerPainter(
            isEndCorner: isEndCorner,
            curlColor: isDark
                ? const Color(0xFF223039)
                : const Color(0xFFE4EAE7),
            shadowColor: isDark
                ? const Color(0x6604080B)
                : const Color(0x281E2A2E),
          ),
          child: Align(
            alignment: isEndCorner
                ? AlignmentDirectional.bottomEnd
                : AlignmentDirectional.bottomStart,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 6),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10.5,
                    color: isDark
                        ? AppColors.darkMutedText
                        : AppColors.lightMutedText,
                    fontWeight: FontWeight.w600,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Takvim yaprağının üst kenarındaki yarım daire yırtma tırtıkları (+ Klasik Duvar cilt delikleri).
class _TopPerforationPainter extends CustomPainter {
  const _TopPerforationPainter({
    required this.notchColor,
    this.binderHoles = false,
  });

  final Color notchColor;
  final bool binderHoles;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..color = notchColor;
    const double r = 3.2;
    const double step = 12.0;
    for (double x = 10; x < size.width - 6; x += step) {
      canvas.drawCircle(Offset(x, 0), r, paint);
    }
    if (binderHoles) {
      final Paint hole = Paint()..color = notchColor;
      final Paint rim = Paint()
        ..color = Colors.black.withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      for (final double frac in const <double>[0.22, 0.78]) {
        final Offset c = Offset(size.width * frac, size.height * 0.72);
        canvas.drawCircle(c, 3.6, hole);
        canvas.drawCircle(c, 3.6, rim);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TopPerforationPainter oldDelegate) =>
      oldDelegate.notchColor != notchColor ||
      oldDelegate.binderHoles != binderHoles;
}

class _NightSerenityShimmerPainter extends CustomPainter {
  const _NightSerenityShimmerPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..color = color.withValues(alpha: 0.11)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    final Paint star = Paint()
      ..color = color.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;

    // Sağ üst ince hilal parıltısı
    final Offset mc = Offset(size.width - 34, 62);
    final Path outer = Path()..addOval(Rect.fromCircle(center: mc, radius: 13));
    final Path inner = Path()
      ..addOval(Rect.fromCircle(center: Offset(mc.dx + 5, mc.dy - 3), radius: 11));
    canvas.drawPath(
      Path.combine(PathOperation.difference, outer, inner),
      stroke,
    );
    for (final Offset o in <Offset>[
      Offset(size.width - 56, 56),
      Offset(28, 72),
      Offset(size.width - 26, 92),
    ]) {
      canvas.drawCircle(o, 1.8, star);
    }
  }

  @override
  bool shouldRepaint(covariant _NightSerenityShimmerPainter oldDelegate) =>
      oldDelegate.color != color;
}

@immutable
class _TarihteBugunEvent {
  const _TarihteBugunEvent({
    required this.id,
    required this.month,
    required this.day,
    required this.hijriDate,
    required this.gregorianYear,
    required this.title,
    required this.summary,
    required this.body,
    required this.category,
    required this.source,
    this.reflection = '',
  });

  final String id;
  final int month;
  final int day;
  final String hijriDate;
  final int gregorianYear;
  final String title;
  final String summary;
  final String body;
  final String category;
  final String source;
  final String reflection;

  factory _TarihteBugunEvent.fromJson(Map<String, dynamic> m) {
    return _TarihteBugunEvent(
      id: (m['id'] ?? '').toString(),
      month: (m['month'] as num?)?.toInt() ?? 1,
      day: (m['day'] as num?)?.toInt() ?? 1,
      hijriDate: (m['hijri_date'] ?? '').toString(),
      gregorianYear: (m['gregorian_year'] as num?)?.toInt() ?? 622,
      title: (m['title'] ?? '').toString(),
      summary: (m['summary'] ?? '').toString(),
      body: (m['body'] ?? m['summary'] ?? '').toString(),
      category: (m['category'] ?? '').toString(),
      source: (m['source'] ?? '').toString(),
      reflection: (m['reflection'] ?? '').toString(),
    );
  }
}

/// Takvim yaprağının alt köşelerindeki yumuşak kıvrık kâğıt katı.
class _CurledCornerPainter extends CustomPainter {
  const _CurledCornerPainter({
    required this.isEndCorner,
    required this.curlColor,
    required this.shadowColor,
  });

  final bool isEndCorner;
  final Color curlColor;
  final Color shadowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Path fold = Path();
    if (isEndCorner) {
      fold
        ..moveTo(size.width, 4)
        ..quadraticBezierTo(size.width * 0.44, 6, size.width * 0.16, size.height)
        ..lineTo(size.width, size.height)
        ..close();
    } else {
      fold
        ..moveTo(0, 4)
        ..quadraticBezierTo(size.width * 0.56, 6, size.width * 0.84, size.height)
        ..lineTo(0, size.height)
        ..close();
    }
    canvas.drawPath(
      fold.shift(const Offset(0, -1.5)),
      Paint()
        ..color = shadowColor
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(fold, Paint()..color = curlColor);
  }

  @override
  bool shouldRepaint(covariant _CurledCornerPainter oldDelegate) =>
      oldDelegate.isEndCorner != isEndCorner ||
      oldDelegate.curlColor != curlColor;
}

class _QuickAccessTile extends StatelessWidget {
  const _QuickAccessTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final PremiumIconId icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;

    return AppTactileScale(
      onTap: onTap,
      borderRadius: 18,
      pressedScale: 0.94,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.nightCard.withValues(alpha: 0.92)
              : AppColors.cardSurface.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppShadows.softCard(brightness),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PremiumIcon(icon, size: 34),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 11.2,
                  color: isDark ? AppColors.darkInkText : AppColors.inkText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpiritualSlideItem {
  const _SpiritualSlideItem({
    required this.tabIndex,
    required this.badge,
    required this.title,
    required this.arabic,
    required this.body,
    required this.sourceRef,
    required this.reflection,
  });

  final int tabIndex;
  final String badge;
  final String title;
  final String arabic;
  final String body;
  final String sourceRef;
  final String reflection;
}

class _SpiritualCarouselCard extends ConsumerWidget {
  const _SpiritualCarouselCard({
    super.key,
    required this.item,
    required this.activeIndex,
    required this.l10n,
    required this.onSelectTab,
    required this.onTapCard,
  });

  final _SpiritualSlideItem item;
  final int activeIndex;
  final AppL10n l10n;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onTapCard;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;
    final List<String> tabLabels = <String>[
      l10n.t('spiritualTabAyet'),
      l10n.t('spiritualTabHadis'),
      l10n.t('spiritualTabDua'),
    ];

    return AppStandardCard(
      surfaceVariant: item.tabIndex % 2,
      showCornerMotif: true,
      borderRadius: 22,
      padding: const EdgeInsets.fromLTRB(16, 13, 14, 12),
      onTap: onTapCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // Üst `Ayet | Hadis | Dua` sekme hapı (`360px 1.30x DE` taşmasız)
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSoftSurface
                            : AppColors.lightSoftSurface,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (int i = 0; i < tabLabels.length; i++)
                            GestureDetector(
                              key: ValueKey<String>(
                                'spiritual_seg_${item.tabIndex}_$i',
                              ),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                onSelectTab(i);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 170),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 4.5,
                                ),
                                decoration: BoxDecoration(
                                  gradient: item.tabIndex == i
                                      ? const LinearGradient(
                                          colors: AppColors.primaryGradient,
                                        )
                                      : null,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  tabLabels[i],
                                  maxLines: 1,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontSize: 11.5,
                                    color: item.tabIndex == i
                                        ? AppColors.cardSurface
                                        : (isDark
                                            ? AppColors.darkMutedText
                                            : AppColors.lightMutedText),
                                    fontWeight: item.tabIndex == i
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Sağ üstte tek Paylaş SVG ikonu
              AppTactileScale(
                key: ValueKey<String>(
                  'vakit_spiritual_share_${item.tabIndex}',
                ),
                borderRadius: 10,
                pressedScale: 0.90,
                onTap: () => showQuickShareSheet(
                  context,
                  ref,
                  payload: QuickSharePayload(
                    categoryLabel: item.badge,
                    title: item.title,
                    body: item.body,
                    arabicText: item.arabic,
                    sourceRef: item.sourceRef,
                  ),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(5),
                  child: AppSvgIcon(AppSvgIconName.share, size: 20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  item.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.38,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.sourceRef,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: isDark
                        ? AppColors.darkMutedText
                        : AppColors.lightMutedText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          // 3 Noktalı sayfa göstergesi
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 0; i < 3; i++) ...[
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: activeIndex == i ? 14 : 5.5,
                  height: 5.5,
                  decoration: BoxDecoration(
                    color: activeIndex == i
                        ? (isDark
                            ? AppColors.sageHighlight
                            : AppColors.sagePrimary)
                        : (isDark
                            ? AppColors.darkMutedText.withValues(alpha: 0.35)
                            : AppColors.lightMutedText.withValues(alpha: 0.28)),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                if (i < 2) const SizedBox(width: 5),
              ],
            ],
          ),
        ],
      ),
    );
  }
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
        backgroundColor: Colors.transparent,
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
                    color: AppColors.sageHighlight,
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
