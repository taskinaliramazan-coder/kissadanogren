import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/turkey_cities.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/location/city_picker_sheet.dart';
import '../../core/services/prayer_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_visual_kit.dart';
import '../../core/theme/appearance_provider.dart';
import '../../core/time/clock_provider.dart';
import '../../core/widgets/app_svg_icons.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../core/widgets/pattern_painters.dart';
import '../../core/widgets/persistent_mini_player.dart';
import '../alarm/alarm_hub_screen.dart';
import '../games/namaz_ogren/namaz_ogren_screen.dart';
import '../home_vakit/goodness_garden_provider.dart';
import '../notes/besmele_defteri_screen.dart';
import '../prayer_times/prayer_times_models.dart';
import '../prayer_times/prayer_times_provider.dart';
import '../qada/qada_tracker_screen.dart';
import '../religious_days/religious_days_screen.dart';
import '../surahs/surah_list_screen.dart';
import '../tasbih/tasbih_controller.dart';
import '../tasbih/tasbih_hub_screen.dart';
import '../tools/goodness_garden_screen.dart';
import '../tools/zakat_calculator_screen.dart';

/// Faz 2 — `İbadet Araçları` Sekmesi:
/// - Üstte `Tesbih & 99 Esma` Hero kartı (sağda canlı dairesel ilerleme halkası `33 / 99`)
/// - Altında 2 sütunlu 6'lı çerçevesiz Bento ızgarası:
///   1. Kur'an-ı Kerim · 2. Abdest & Namaz · 3. Kaza Takibi
///   4. Zekât & Fitre · 5. İmsakiye · 6. Ezan Alarmları
/// - Altında kompakt Dini Günler & Takvim Yaprağı erişim satırı.
class WorshipHubScreen extends ConsumerWidget {
  const WorshipHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final TasbihState tasbihState = ref.watch(tasbihControllerProvider);
    final GoodnessGardenState gardenState = ref.watch(goodnessGardenProvider);
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;
    final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final double tileHeight = textScale > 1.15 ? 148.0 : 128.0;

    final int currentCount = tasbihState.activeSession?.currentCount ?? 0;
    final int targetCount = (tasbihState.activeSession?.targetCount ?? 99) > 0
        ? (tasbihState.activeSession?.targetCount ?? 99)
        : 99;
    final double progress = (currentCount / targetCount).clamp(0.0, 1.0);
    final String activeDhikrTitle =
        tasbihState.activeSession?.title.trim().isNotEmpty == true
            ? tasbihState.activeSession!.title
            : l10n.t('worshipTasbihSubtitle');

    final List<_WorshipBentoItem> cards = <_WorshipBentoItem>[
      _WorshipBentoItem(
        keyName: 'worship_card_quran',
        icon: AppSvgIconName.quran,
        title: l10n.t('exploreQuran'),
        subtitle: l10n.t('worshipQuranSubtitle'),
        onTap: () => _push(
          context,
          Scaffold(
            appBar: AppBar(title: Text(l10n.t('exploreQuran'))),
            body: const SafeArea(child: SurahListScreen()),
            bottomNavigationBar: const PersistentMiniPlayer(),
          ),
        ),
      ),
      _WorshipBentoItem(
        keyName: 'worship_card_wudu',
        icon: AppSvgIconName.wuduPrayer,
        title: l10n.t('worshipWuduTitle'),
        subtitle: l10n.t('worshipWuduSubtitle'),
        onTap: () => _push(context, const NamazOgrenScreen()),
      ),
      _WorshipBentoItem(
        keyName: 'worship_card_qada',
        icon: AppSvgIconName.qadaCheck,
        title: l10n.t('worshipQadaTitle'),
        subtitle: l10n.t('worshipQadaSubtitle'),
        onTap: () => _push(context, const QadaTrackerScreen()),
      ),
      _WorshipBentoItem(
        keyName: 'worship_card_zakat',
        icon: AppSvgIconName.zakatScale,
        title: l10n.t('worshipZakatTitle'),
        subtitle: l10n.t('worshipZakatSubtitle'),
        onTap: () => _push(context, const ZakatCalculatorScreen()),
      ),
      _WorshipBentoItem(
        keyName: 'worship_card_imsakiye',
        icon: AppSvgIconName.imsakiye,
        title: l10n.t('worshipImsakiyeTitle'),
        subtitle: l10n.t('worshipImsakiyeSubtitle'),
        onTap: () => _push(context, const MonthlyImsakiyeScreen()),
      ),
      _WorshipBentoItem(
        keyName: 'worship_card_alarms',
        icon: AppSvgIconName.alarmBell,
        title: l10n.t('worshipAlarmsTitle'),
        subtitle: l10n.t('worshipAlarmsSubtitle'),
        onTap: () => _push(
          context,
          Scaffold(
            appBar: AppBar(title: Text(l10n.t('worshipAlarmsTitle'))),
            body: const SafeArea(child: AlarmHubScreen()),
          ),
        ),
      ),
    ];

    return CustomScrollView(
      key: const ValueKey<String>('worship_hub_screen'),
      slivers: [
        // 1) Üst Hero Kartı: `Tesbih & 99 Esma` + sağda canlı dairesel ilerleme halkası
        SliverPadding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTheme.pageHorizontalPadding,
            10,
            AppTheme.pageHorizontalPadding,
            14,
          ),
          sliver: SliverToBoxAdapter(
            child: AppTactileScale(
              key: const ValueKey<String>('worship_hero_tasbih'),
              borderRadius: 24,
              pressedScale: 0.985,
              onTap: () => _push(
                context,
                Scaffold(
                  appBar: AppBar(title: Text(l10n.t('worshipTasbihTitle'))),
                  body: const SafeArea(child: TasbihHubScreen()),
                ),
              ),
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                    colors: AppColors.primaryGradient,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: AppShadows.elevatedCard(brightness),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: CornerGirihPainter(
                              color: Colors.white,
                              opacity: 0.10,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 20,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const PremiumIcon(
                                    PremiumIconId.tesbih,
                                    size: 40,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    l10n.t('worshipTasbihTitle'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.cardSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    activeDhikrTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        theme.textTheme.bodySmall?.copyWith(
                                      color:
                                          Colors.white.withValues(alpha: 0.86),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            // Canlı dairesel ilerleme halkası (`4 / 33` — 64px sıfır kesilme)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: SizedBox(
                                key: const ValueKey<String>(
                                  'worship_tasbih_progress_ring',
                                ),
                                width: 64,
                                height: 64,
                                child: CustomPaint(
                                  painter: _TasbihRingPainter(progress: progress),
                                  child: Center(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          '$currentCount / $targetCount',
                                          maxLines: 1,
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                            color: AppColors.cardSurface,
                                            fontWeight: FontWeight.w800,
                                            fontFeatures:
                                                AppTheme.tabularFigures,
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
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        // 2) 2 Sütunlu 6'lı Çerçevesiz Bento Izgarası (sıfır kesilen başlık)
        SliverPadding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTheme.pageHorizontalPadding,
            0,
            AppTheme.pageHorizontalPadding,
            14,
          ),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: AppTheme.cardGap,
              mainAxisSpacing: AppTheme.cardGap,
              mainAxisExtent: tileHeight,
            ),
            delegate: SliverChildBuilderDelegate(
              (BuildContext context, int index) {
                return _WorshipBentoTile(
                  item: cards[index],
                  surfaceVariant: (index + (index ~/ 2)) % 2,
                );
              },
              childCount: cards.length,
            ),
          ),
        ),

        // 3) İyilik Bahçesi (Zeytin Fidanı) erişim kartı (0px çerçeve)
        SliverPadding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTheme.pageHorizontalPadding,
            0,
            AppTheme.pageHorizontalPadding,
            12,
          ),
          sliver: SliverToBoxAdapter(
            child: AppStandardCard(
              key: const ValueKey<String>('worship_card_garden'),
              surfaceVariant: 0,
              showCornerMotif: true,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              borderRadius: 20,
              onTap: () => _push(context, const GoodnessGardenScreen()),
              child: Row(
                children: [
                  const PremiumIcon(
                    PremiumIconId.iyilikBahcesi,
                    size: 42,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.goodnessGardenTitle(''),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          () {
                            final String todayKey =
                                formatDateKey(ref.watch(clockProvider)());
                            final String? intent =
                                gardenState.activeIntentionOn(todayKey);
                            if (intent != null && intent.isNotEmpty) {
                              return '${gardenState.oliveStage.stageNumber}/7 · $intent';
                            }
                            return '${gardenState.oliveStage.stageNumber}/7 · ${gardenState.oliveStage.localizedLabel(l10n)}';
                          }(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: isDark
                        ? AppColors.darkMutedText
                        : AppColors.lightMutedText,
                  ),
                ],
              ),
            ),
          ),
        ),

        // 4) Besmele Defteri (`Notlarım`) erişim kartı (+ yüzen bar 112px boşluk)
        SliverPadding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTheme.pageHorizontalPadding,
            0,
            AppTheme.pageHorizontalPadding,
            112,
          ),
          sliver: SliverToBoxAdapter(
            child: AppStandardCard(
              key: const ValueKey<String>('worship_card_notes'),
              surfaceVariant: 1,
              showCornerMotif: true,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              borderRadius: 20,
              onTap: () => _push(context, const BesmeleDefteriScreen()),
              child: Row(
                children: [
                  const PremiumIcon(
                    PremiumIconId.notlar,
                    size: 42,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.t('besmeleNotesTitle'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.t('besmeleNotesCardSub'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: isDark
                        ? AppColors.darkMutedText
                        : AppColors.lightMutedText,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }
}

class _WorshipBentoItem {
  const _WorshipBentoItem({
    required this.keyName,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String keyName;
  final AppSvgIconName icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

class _WorshipBentoTile extends StatelessWidget {
  const _WorshipBentoTile({
    required this.item,
    this.surfaceVariant = 0,
  });

  final _WorshipBentoItem item;
  final int surfaceVariant;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    return AppStandardCard(
      key: ValueKey<String>(item.keyName),
      surfaceVariant: surfaceVariant,
      showCornerMotif: true,
      padding: const EdgeInsets.all(15),
      borderRadius: 20,
      onTap: item.onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSvgIcon(item.icon, size: 42),
              const Spacer(),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: isDark
                    ? AppColors.darkMutedText
                    : AppColors.lightMutedText,
              ),
            ],
          ),
          const Spacer(),
          Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            item.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: isDark
                  ? AppColors.darkMutedText
                  : AppColors.lightMutedText,
            ),
          ),
        ],
      ),
    );
  }
}

class _TasbihRingPainter extends CustomPainter {
  const _TasbihRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = math.min(size.width, size.height) / 2 - 4.5;

    // Arka halka
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0,
    );

    // İlerleme yayı (en az hafif başlangıç görünürlüğü ile canlı his)
    final double sweep = (progress <= 0 ? 0.04 : progress) * 2 * math.pi;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = AppColors.cardSurface
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _TasbihRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Tam sayfa 2 sekmeli tarih detayı ekranı:
/// 1) `Haftalık Namaz Vakitleri` (bugünden itibaren 7 gün, tam 6 vakit tablosu, bugün vurgulu)
/// 2) `Dini Özel Günler` (Kandiller, Ramazan, Bayramlar, Aşure, Hicrî Yılbaşı — kalan gün geri sayımı)
class DaysAndCalendarScreen extends ConsumerStatefulWidget {
  const DaysAndCalendarScreen({super.key, this.initialSection = 0});

  final int initialSection;

  @override
  ConsumerState<DaysAndCalendarScreen> createState() =>
      _DaysAndCalendarScreenState();
}

class _DaysAndCalendarScreenState extends ConsumerState<DaysAndCalendarScreen> {
  late int _section = widget.initialSection.clamp(0, 1);

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final PrayerTimesState prayerState =
        ref.watch(prayerTimesControllerProvider);
    final DateTime now = ref.watch(clockProvider)();
    final int hijriOffset = ref.watch(hijriOffsetDaysProvider);
    final ThemeData theme = Theme.of(context);
    final AppColorTokens tokens = AppColorTokens.of(context);
    final String todayKey = formatDateKey(now);

    final List<DailyPrayerTimes> weekDays =
        (prayerState.bundle?.upcomingDays.length ?? 0) >= 7
            ? prayerState.bundle!.upcomingDays.take(7).toList()
            : OfflinePrayerService.calculateRange(
                cityName: prayerState.city.name,
                latitude: prayerState.city.latitude,
                longitude: prayerState.city.longitude,
                startDate: now,
                days: 7,
                hijriOffsetDays: hijriOffset,
              );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _section == 0
              ? l10n.t('weeklyPrayerTimesTab')
              : l10n.t('religiousSpecialDaysTab'),
        ),
      ),
      body: AmbientGeometricBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppTheme.pageHorizontalPadding,
                  8,
                  AppTheme.pageHorizontalPadding,
                  10,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    key: const ValueKey<String>('date_detail_segmented_tabs'),
                    showSelectedIcon: false,
                    segments: <ButtonSegment<int>>[
                      ButtonSegment<int>(
                        value: 0,
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            l10n.t('weeklyPrayerTimesTab'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      ButtonSegment<int>(
                        value: 1,
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            l10n.t('religiousSpecialDaysTab'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    selected: <int>{_section},
                    onSelectionChanged: (Set<int> s) =>
                        setState(() => _section = s.first),
                  ),
                ),
              ),
              Expanded(
                child: _section == 0
                    ? ListView(
                        key: const ValueKey<String>('weekly_prayers_list'),
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          AppTheme.pageHorizontalPadding,
                          2,
                          AppTheme.pageHorizontalPadding,
                          24,
                        ),
                        children: [
                          AppStandardCard(
                            padding: const EdgeInsets.all(0),
                            borderRadius: 22,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: tokens.primaryLinearGradient,
                                  ),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 80,
                                        child: Text(
                                          prayerState.city.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            color: tokens.onAccent,
                                          ),
                                        ),
                                      ),
                                      for (final PrayerName p
                                          in PrayerName.values)
                                        Expanded(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              l10n.prayerName(p),
                                              maxLines: 1,
                                              textAlign: TextAlign.center,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                                color: tokens.onAccent,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Column(
                                    children: [
                                      for (int i = 0;
                                          i < weekDays.length;
                                          i++) ...[
                                        Builder(
                                          builder: (BuildContext ctx) {
                                            final DailyPrayerTimes d =
                                                weekDays[i];
                                            final bool isToday =
                                                d.dateKey == todayKey;
                                            final DateTime dt =
                                                parseDateKey(d.dateKey);
                                            return Container(
                                              key: ValueKey<String>(
                                                'weekly_prayer_row_$i',
                                              ),
                                              margin: const EdgeInsets.only(
                                                bottom: 6,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 11,
                                              ),
                                              decoration: BoxDecoration(
                                                gradient: isToday
                                                    ? tokens
                                                        .primaryLinearGradient
                                                    : null,
                                                color: isToday
                                                    ? null
                                                    : (i.isOdd
                                                        ? tokens.surfaceElevated
                                                            .withValues(
                                                                alpha: 0.50)
                                                        : Colors.transparent),
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                              ),
                                              child: Row(
                                                children: [
                                                  SizedBox(
                                                    width: 78,
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        FittedBox(
                                                          fit: BoxFit.scaleDown,
                                                          alignment:
                                                              AlignmentDirectional
                                                                  .centerStart,
                                                          child: Text(
                                                            formatLocalizedImsakiyeDate(
                                                              ctx,
                                                              dt,
                                                              language:
                                                                  l10n.language,
                                                            ),
                                                            maxLines: 1,
                                                            style: theme
                                                                .textTheme
                                                                .labelSmall
                                                                ?.copyWith(
                                                              fontWeight: isToday
                                                                  ? FontWeight
                                                                      .w800
                                                                  : FontWeight
                                                                      .w600,
                                                              color: isToday
                                                                  ? tokens
                                                                      .onAccent
                                                                  : tokens
                                                                      .textPrimary,
                                                              fontFeatures: AppTheme
                                                                  .tabularFigures,
                                                            ),
                                                          ),
                                                        ),
                                                        if (isToday)
                                                          Text(
                                                            l10n.t('todayBadge'),
                                                            maxLines: 1,
                                                            style: theme
                                                                .textTheme
                                                                .labelSmall
                                                                ?.copyWith(
                                                              fontSize: 9.5,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                              color: tokens
                                                                  .onAccent
                                                                  .withValues(
                                                                      alpha:
                                                                          0.88),
                                                            ),
                                                          ),
                                                      ],
                                                    ),
                                                  ),
                                                  for (final PrayerName p
                                                      in PrayerName.values)
                                                    Expanded(
                                                      child: FittedBox(
                                                        fit: BoxFit.scaleDown,
                                                        child: Text(
                                                          d.timeFor(p),
                                                          maxLines: 1,
                                                          textAlign:
                                                              TextAlign.center,
                                                          style: theme.textTheme
                                                              .labelSmall
                                                              ?.copyWith(
                                                            fontWeight: isToday
                                                                ? FontWeight
                                                                    .w800
                                                                : FontWeight
                                                                    .w500,
                                                            color: isToday
                                                                ? tokens
                                                                    .onAccent
                                                                : tokens
                                                                    .textPrimary,
                                                            fontFeatures: AppTheme
                                                                .tabularFigures,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    : const ReligiousDaysScreen(embedded: true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tam sayfa `İmsakiye` (30 Günlük Tablo) ekranı — yerel tarih & sabit genişlikli rakamlar.
class MonthlyImsakiyeScreen extends ConsumerWidget {
  const MonthlyImsakiyeScreen({super.key});

  Future<void> _pickCity(
    BuildContext context,
    WidgetRef ref,
    TurkeyCity current,
  ) async {
    final TurkeyCity? picked = await showModalBottomSheet<TurkeyCity>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => TurkeyCityPickerSheet(selectedCity: current),
    );
    if (picked != null) {
      await ref.read(prayerTimesControllerProvider.notifier).selectCity(picked);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final PrayerTimesState prayerState =
        ref.watch(prayerTimesControllerProvider);
    final AppAppearanceState appearance = ref.watch(appAppearanceProvider);
    final DateTime now = ref.watch(clockProvider)();
    final int hijriOffset = ref.watch(hijriOffsetDaysProvider);
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;
    final AppColorTokens tokens = AppColorTokens.of(context);
    final String todayKey = formatDateKey(now);

    final List<DailyPrayerTimes> days =
        prayerState.bundle?.upcomingDays.isNotEmpty == true
            ? prayerState.bundle!.upcomingDays
            : OfflinePrayerService.calculateRange(
                cityName: prayerState.city.name,
                latitude: prayerState.city.latitude,
                longitude: prayerState.city.longitude,
                startDate: now,
                days: 30,
                hijriOffsetDays: hijriOffset,
              );

    final Gradient? surfaceGradient =
        appearance.cardSurface == VakitCardSurface.softGradientGlass
            ? LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: <Color>[
                  Color.lerp(tokens.surface, tokens.mistStart,
                          isDark ? 0.18 : 0.28) ??
                      tokens.surface,
                  tokens.surface,
                  Color.lerp(tokens.surface, tokens.mistEnd,
                          isDark ? 0.14 : 0.22) ??
                      tokens.surface,
                ],
              )
            : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('worshipImsakiyeTitle')),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: AppPillChip(
              label: prayerState.city.name,
              selected: false,
              leadingIcon: Icons.location_on_outlined,
              onTap: () => _pickCity(context, ref, prayerState.city),
            ),
          ),
        ],
      ),
      body: AmbientGeometricBackdrop(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
            child: Container(
              decoration: BoxDecoration(
                color: surfaceGradient == null ? tokens.surface : null,
                gradient: surfaceGradient,
                borderRadius: BorderRadius.circular(24),
                boxShadow: AppShadows.heroCard(brightness),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(
                  children: [
                    if (appearance.cardSurface == VakitCardSurface.seljukArch ||
                        appearance.cardSurface == VakitCardSurface.classicWall)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: CornerGirihPainter(
                              color: tokens.accentStart,
                              opacity: isDark ? 0.07 : 0.055,
                              showBottomLeft: true,
                            ),
                          ),
                        ),
                      ),
                    Column(
                      children: [
                        // Modern yumuşak sütun başlık bandı
                        Container(
                          key: const ValueKey<String>('imsakiye_header_row'),
                          decoration: BoxDecoration(
                            gradient: tokens.primaryLinearGradient,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 82,
                                child: Text(
                                  l10n.t('imsakiyeColumnDate'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: tokens.onAccent,
                                  ),
                                ),
                              ),
                              for (final PrayerName p in PrayerName.values)
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      l10n.prayerName(p),
                                      maxLines: 1,
                                      textAlign: TextAlign.center,
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: tokens.onAccent,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: ListView.builder(
                            key: const ValueKey<String>('imsakiye_30_list'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 8,
                            ),
                            itemCount: days.length,
                            itemBuilder: (BuildContext context, int index) {
                              final DailyPrayerTimes d = days[index];
                              final bool isToday = d.dateKey == todayKey;
                              final DateTime dt = parseDateKey(d.dateKey);

                              return Container(
                                key: isToday
                                    ? const ValueKey<String>(
                                        'imsakiye_today_row',
                                      )
                                    : ValueKey<String>('imsakiye_row_$index'),
                                margin: const EdgeInsets.only(bottom: 5),
                                decoration: BoxDecoration(
                                  gradient: isToday
                                      ? tokens.primaryLinearGradient
                                      : null,
                                  color: isToday
                                      ? null
                                      : (index.isOdd
                                          ? tokens.surfaceElevated
                                              .withValues(alpha: 0.45)
                                          : Colors.transparent),
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: isToday
                                      ? AppShadows.softCard(brightness)
                                      : null,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 11,
                                ),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 78,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment:
                                                AlignmentDirectional.centerStart,
                                            child: Text(
                                              formatLocalizedImsakiyeDate(
                                                context,
                                                dt,
                                                language: l10n.language,
                                              ),
                                              maxLines: 1,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                fontWeight: isToday
                                                    ? FontWeight.w800
                                                    : FontWeight.w600,
                                                color: isToday
                                                    ? tokens.onAccent
                                                    : tokens.textPrimary,
                                                fontFeatures:
                                                    AppTheme.tabularFigures,
                                              ),
                                            ),
                                          ),
                                          if (isToday)
                                            Text(
                                              l10n.t('imsakiyeTodayPill'),
                                              maxLines: 1,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w700,
                                                color: tokens.onAccent
                                                    .withValues(alpha: 0.85),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    for (final PrayerName p
                                        in PrayerName.values)
                                      Expanded(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            d.timeFor(p),
                                            maxLines: 1,
                                            textAlign: TextAlign.center,
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                              fontWeight: isToday
                                                  ? FontWeight.w800
                                                  : FontWeight.w500,
                                              color: isToday
                                                  ? tokens.onAccent
                                                  : tokens.textPrimary,
                                              fontFeatures:
                                                  AppTheme.tabularFigures,
                                            ),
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
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
