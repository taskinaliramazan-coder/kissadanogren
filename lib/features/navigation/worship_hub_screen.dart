import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/turkey_cities.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/location/city_picker_sheet.dart';
import '../../core/services/prayer_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/time/clock_provider.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../core/widgets/custom_icons.dart';
import '../alarm/alarm_hub_screen.dart';
import '../calendar_leaf/tear_off_calendar_card.dart';
import '../prayer_times/prayer_times_models.dart';
import '../prayer_times/prayer_times_provider.dart';
import '../qada/qada_tracker_screen.dart';
import '../qibla/qibla_mosques_tab.dart';
import '../religious_days/religious_days_screen.dart';
import '../tasbih/tasbih_hub_screen.dart';
import '../tools/zakat_calculator_screen.dart';

/// Faz 1 — `İbadet` Sekmesi (2 Sütunlu `GridView` kartları):
/// 1. Kıble Pusulası & Yakın Camiler
/// 2. Tesbih & 99 Esma
/// 3. Kaza Namazı Takibi (tam sayfa `Scaffold`, kompakt üst özet, 6 vakit sayacı görünür)
/// 4. Zekât Hesaplayıcı
/// 5. Aylık 30 Günlük İmsakiye
/// 6. Dini Günler & Yırtılan Takvim Yaprağı
/// 7. Ezan Alarmları (mevcut alarm & hatırlatma merkezi korunur)
class WorshipHubScreen extends ConsumerWidget {
  const WorshipHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final double tileHeight = (textScale > 1.15 ? 168.0 : 148.0);

    final List<_WorshipCardItem> cards = <_WorshipCardItem>[
      _WorshipCardItem(
        keyName: 'worship_card_qibla',
        icon: KoIconType.qibla,
        accent: AppColors.accentQibla,
        title: l10n.t('worshipQiblaTitle'),
        subtitle: l10n.t('worshipQiblaSubtitle'),
        onTap: () => _push(
          context,
          Scaffold(
            appBar: AppBar(title: Text(l10n.t('worshipQiblaTitle'))),
            body: const SafeArea(child: QiblaMosquesTab()),
          ),
        ),
      ),
      _WorshipCardItem(
        keyName: 'worship_card_tasbih',
        icon: KoIconType.tasbih,
        accent: AppColors.accentTasbih,
        title: l10n.t('worshipTasbihTitle'),
        subtitle: l10n.t('worshipTasbihSubtitle'),
        onTap: () => _push(
          context,
          Scaffold(
            appBar: AppBar(title: Text(l10n.t('worshipTasbihTitle'))),
            body: const SafeArea(child: TasbihHubScreen()),
          ),
        ),
      ),
      _WorshipCardItem(
        keyName: 'worship_card_qada',
        icon: KoIconType.qada,
        accent: AppColors.accentVakit,
        title: l10n.t('worshipQadaTitle'),
        subtitle: l10n.t('worshipQadaSubtitle'),
        onTap: () => _push(context, const QadaTrackerScreen()),
      ),
      _WorshipCardItem(
        keyName: 'worship_card_zakat',
        icon: KoIconType.zakat,
        accent: AppColors.accentKissa,
        title: l10n.t('worshipZakatTitle'),
        subtitle: l10n.t('worshipZakatSubtitle'),
        onTap: () => _push(context, const ZakatCalculatorScreen()),
      ),
      _WorshipCardItem(
        keyName: 'worship_card_imsakiye',
        icon: KoIconType.imsakiye,
        accent: AppColors.accentSky,
        title: l10n.t('worshipImsakiyeTitle'),
        subtitle: l10n.t('worshipImsakiyeSubtitle'),
        onTap: () => _push(context, const MonthlyImsakiyeScreen()),
      ),
      _WorshipCardItem(
        keyName: 'worship_card_days',
        icon: KoIconType.days,
        accent: AppColors.accentDays,
        title: l10n.t('worshipDaysTitle'),
        subtitle: l10n.t('worshipDaysSubtitle'),
        onTap: () => _push(context, const _DaysAndCalendarPage()),
      ),
      _WorshipCardItem(
        keyName: 'worship_card_alarms',
        icon: KoIconType.alarm,
        accent: AppColors.accentAlarm,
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
        SliverPadding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTheme.pageHorizontalPadding,
            10,
            AppTheme.pageHorizontalPadding,
            14,
          ),
          sliver: SliverToBoxAdapter(
            child: AppSectionHeader(
              title: l10n.t('worshipHeaderTitle'),
              subtitle: l10n.t('worshipHeaderSubtitle'),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTheme.pageHorizontalPadding,
            0,
            AppTheme.pageHorizontalPadding,
            24,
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
                return _WorshipGridTile(item: cards[index]);
              },
              childCount: cards.length,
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

class _WorshipCardItem {
  const _WorshipCardItem({
    required this.keyName,
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String keyName;
  final KoIconType icon;
  final ModuleAccent accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

class _WorshipGridTile extends StatelessWidget {
  const _WorshipGridTile({required this.item});

  final _WorshipCardItem item;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final Color fg = item.accent.foreground(brightness);
    final Color tint = item.accent.tint(brightness);

    return AppStandardCard(
      key: ValueKey<String>(item.keyName),
      padding: const EdgeInsets.all(16),
      onTap: item.onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: fg.withValues(alpha: 0.22)),
                ),
                alignment: Alignment.center,
                child: KoCustomIcon(
                  type: item.icon,
                  size: 22,
                  color: fg,
                ),
              ),
              const Spacer(),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
          const Spacer(),
          Text(
            item.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(height: 1.25),
          ),
          const SizedBox(height: 4),
          Text(
            item.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(color: fg),
          ),
        ],
      ),
    );
  }
}

/// Tam sayfa `Dini Günler & Yırtılan Takvim Yaprağı` ekranı.
class _DaysAndCalendarPage extends ConsumerStatefulWidget {
  const _DaysAndCalendarPage();

  @override
  ConsumerState<_DaysAndCalendarPage> createState() =>
      _DaysAndCalendarPageState();
}

class _DaysAndCalendarPageState extends ConsumerState<_DaysAndCalendarPage> {
  int _section = 0;

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final PrayerTimesState prayerState =
        ref.watch(prayerTimesControllerProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('worshipDaysTitle'))),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppTheme.pageHorizontalPadding,
                8,
                AppTheme.pageHorizontalPadding,
                8,
              ),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: <ButtonSegment<int>>[
                    ButtonSegment<int>(
                      value: 0,
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          l10n.t('calendarTab'),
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
                          l10n.t('religiousDaysTab'),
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
                  ? Builder(
                      builder: (BuildContext context) {
                        final DateTime now = ref.watch(clockProvider)();
                        final int hijriOffset =
                            ref.watch(hijriOffsetDaysProvider);
                        final DailyPrayerTimes resolvedToday =
                            prayerState.bundle?.today ??
                                OfflinePrayerService.calculateRange(
                                  cityName: prayerState.city.name,
                                  latitude: prayerState.city.latitude,
                                  longitude: prayerState.city.longitude,
                                  startDate: now,
                                  days: 1,
                                  hijriOffsetDays: hijriOffset,
                                ).first;
                        return ListView(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            AppTheme.pageHorizontalPadding,
                            8,
                            AppTheme.pageHorizontalPadding,
                            24,
                          ),
                          children: [
                            TearOffCalendarCard(
                              todayPrayer: resolvedToday,
                              cityName: prayerState.city.name,
                            ),
                          ],
                        );
                      },
                    )
                  : const ReligiousDaysScreen(embedded: true),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tam sayfa `Aylık 30 Günlük İmsakiye` ekranı (yerel tarih & sabit genişlikli rakamlar).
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
    final DateTime now = ref.watch(clockProvider)();
    final int hijriOffset = ref.watch(hijriOffsetDaysProvider);
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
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
      body: SafeArea(
        child: Column(
          children: [
            // Sabit sütun başlıkları (Tarih | İmsak | Güneş | Öğle | İkindi | Akşam | Yatsı)
            Container(
              key: const ValueKey<String>('imsakiye_header_row'),
              color: isDark
                  ? AppColors.darkSoftSurface
                  : AppColors.lightSoftSurface,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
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
                        color: isDark
                            ? AppColors.darkInkText
                            : AppColors.lapisPrimary,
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
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? AppColors.darkInkText
                                : AppColors.lapisPrimary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.separated(
                key: const ValueKey<String>('imsakiye_30_list'),
                itemCount: days.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (BuildContext context, int index) {
                  final DailyPrayerTimes d = days[index];
                  final bool isToday = d.dateKey == todayKey;
                  final DateTime dt = parseDateKey(d.dateKey);
                  final Color petrol = isDark
                      ? AppColors.aegeanPetrolDark
                      : AppColors.aegeanPetrol;

                  return Container(
                    key: isToday
                        ? const ValueKey<String>('imsakiye_today_row')
                        : ValueKey<String>('imsakiye_row_$index'),
                    decoration: BoxDecoration(
                      color: isToday
                          ? petrol.withValues(alpha: isDark ? 0.24 : 0.13)
                          : Colors.transparent,
                      border: isToday
                          ? BorderDirectional(
                              start: BorderSide(color: petrol, width: 3.5),
                            )
                          : null,
                    ),
                    padding: EdgeInsetsDirectional.fromSTEB(
                      isToday ? 8.5 : 12,
                      11,
                      12,
                      11,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 82,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              formatLocalizedImsakiyeDate(
                                context,
                                dt,
                                language: l10n.language,
                              ),
                              maxLines: 1,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight:
                                    isToday ? FontWeight.w800 : FontWeight.w600,
                                color: isToday
                                    ? (isDark
                                        ? AppColors.darkAccent
                                        : AppColors.aegeanPetrol)
                                    : theme.colorScheme.onSurface,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                          ),
                        ),
                        for (final PrayerName p in PrayerName.values)
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                d.timeFor(p),
                                maxLines: 1,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: isToday
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: isToday
                                      ? (isDark
                                          ? AppColors.darkInkText
                                          : AppColors.lapisPrimary)
                                      : theme.colorScheme.onSurface,
                                  fontFeatures: AppTheme.tabularFigures,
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
      ),
    );
  }
}
