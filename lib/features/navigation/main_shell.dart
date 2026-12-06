import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/notifications/notification_provider.dart';
import '../../core/services/remote_sync_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/time/clock_provider.dart';
import '../../core/widgets/brand_logo.dart';
import '../../core/widgets/custom_icons.dart';
import '../calendar_leaf/tear_off_calendar_card.dart';
import '../favorites/favorites_screen.dart';
import '../home/kissa_home_screen.dart';
import '../home_vakit/home_vakit_screen.dart';
import '../mosques/nearby_mosques_view.dart';
import '../prayer_times/prayer_times_models.dart';
import '../prayer_times/prayer_times_provider.dart';
import '../qibla/qibla_compass_view.dart';
import '../religious_days/religious_days_screen.dart';
import '../settings/settings_screen.dart';
import '../surahs/surah_list_screen.dart';
import '../taboo/taboo_game_screen.dart';
import '../tasbih/tasbih_screen.dart';

/// Aktif alt sekme indeksini tutan Riverpod Notifier (6 kesin sekme: 0..5).
class SelectedTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) {
    state = index.clamp(0, 5);
  }
}

final selectedTabProvider = NotifierProvider<SelectedTabNotifier, int>(
  SelectedTabNotifier.new,
);

/// Üst ikili geçiş hapı durumu (null = alt sekme aktif, 0 = Kur'an, 1 = Kıssa).
class TopOverlayModeNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  void openQuran() => state = 0;
  void openKissa() => state = 1;
  void clear() => state = null;
}

final topOverlayModeProvider = NotifierProvider<TopOverlayModeNotifier, int?>(
  TopOverlayModeNotifier.new,
);

/// Kıssadan Öğren — Kesin Navigasyon İskeleti (Şartname Bölüm 4):
/// - Üst Bar Satır 1: Sol üstte marka logosu + vakte/özel günlere duyarlı canlı selamlama;
///   sağda yalnızca Favori & Hisse Defterim ve Ayarlar.
/// - Üst Bar Satır 2: İkili üst geçiş hapı (`Kur'an | Kıssa`).
/// - 6 Tek Kelimelik Alt Sekme: Vakit · Alarm · Günler · Oyun · Kıble · Tesbih.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      try {
        ref.read(remoteSyncServiceProvider).syncChangedModules();
      } catch (_) {}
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

  @override
  Widget build(BuildContext context) {
    ref.listen<NotificationCenterState>(
      notificationCenterProvider,
      (_, _) {},
    );
    final int currentIndex = ref.watch(selectedTabProvider);
    final int? topOverlay = ref.watch(topOverlayModeProvider);
    final AppLanguage lang = ref.watch(appLanguageProvider);
    final AppL10n l10n = AppL10n(lang);
    final String displayName = ref.watch(userDisplayNameProvider);
    final DateTime now = ref.watch(clockProvider)();
    final PrayerTimesState prayerState =
        ref.watch(prayerTimesControllerProvider);
    final DailyPrayerTimes? todayPrayer = prayerState.bundle?.today;
    final PrayerName? activePrayer = todayPrayer != null
        ? calculateNextPrayerInfo(
            today: todayPrayer,
            now: now,
            tomorrow: prayerState.bundle?.tomorrow,
          ).currentPrayer
        : null;

    final String greeting = l10n.buildLiveGreeting(
      now: now,
      displayName: displayName,
      currentPrayer: activePrayer,
      specialReligiousDayTitle: _findTodayReligiousDay(now),
    );

    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color copper =
        isDark ? AppColors.dawnCopperDark : AppColors.dawnCopper;

    final List<Widget> bottomPages = <Widget>[
      HomeVakitScreen(
        key: const ValueKey<String>('tab_vakit'),
        onOpenKissa: () => ref.read(topOverlayModeProvider.notifier).openKissa(),
        onOpenQuran: () => ref.read(topOverlayModeProvider.notifier).openQuran(),
        onOpenTasbih: () {
          ref.read(topOverlayModeProvider.notifier).clear();
          ref.read(selectedTabProvider.notifier).select(5);
        },
      ),
      const _AlarmPreviewTab(key: ValueKey<String>('tab_alarm')),
      _DaysHubTab(
        key: const ValueKey<String>('tab_days'),
        todayPrayer: todayPrayer,
        cityName: prayerState.city.name,
      ),
      const _GamesPreviewTab(key: ValueKey<String>('tab_games')),
      const _QiblaHubTab(key: ValueKey<String>('tab_qibla')),
      const TasbihScreen(
        key: ValueKey<String>('tab_tasbih'),
        embedded: true,
      ),
    ];

    Widget activeBody;
    if (topOverlay == 0) {
      activeBody = const SurahListScreen(
        key: ValueKey<String>('top_screen_quran'),
      );
    } else if (topOverlay == 1) {
      activeBody = KissaHomeScreen(
        key: const ValueKey<String>('top_screen_kissa'),
        onOpenWorshipTab: () {
          ref.read(topOverlayModeProvider.notifier).clear();
          ref.read(selectedTabProvider.notifier).select(0);
        },
        onOpenQuranTab: () =>
            ref.read(topOverlayModeProvider.notifier).openQuran(),
      );
    } else {
      activeBody = bottomPages[currentIndex];
    }

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 54,
        titleSpacing: 14,
        title: Row(
          children: [
            const BrandLogo(size: 24),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.t('appName'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontFamily: AppTheme.displayFontFamily,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    greeting,
                    key: const ValueKey<String>('live_greeting_text'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: copper,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('quick_action_favorites'),
            tooltip: l10n.t('favoritesTitle'),
            icon: const Icon(Icons.bookmark_outline_rounded, size: 22),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const FavoritesScreen(),
                ),
              );
            },
          ),
          IconButton(
            key: const ValueKey<String>('quick_action_settings'),
            tooltip: l10n.t('settingsTitle'),
            icon: const Icon(Icons.settings_outlined, size: 22),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SettingsScreen(),
                ),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(44),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: Row(
              children: [
                Expanded(
                  child: _TopQuickPill(
                    key: const ValueKey<String>('top_pill_quran'),
                    icon: KoIconType.quran,
                    label: l10n.t('pillQuran'),
                    active: topOverlay == 0,
                    onTap: () {
                      if (topOverlay == 0) {
                        ref.read(topOverlayModeProvider.notifier).clear();
                      } else {
                        ref.read(topOverlayModeProvider.notifier).openQuran();
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TopQuickPill(
                    key: const ValueKey<String>('top_pill_kissa'),
                    icon: KoIconType.kissa,
                    label: l10n.t('pillKissa'),
                    active: topOverlay == 1,
                    onTap: () {
                      if (topOverlay == 1) {
                        ref.read(topOverlayModeProvider.notifier).clear();
                      } else {
                        ref.read(topOverlayModeProvider.notifier).openKissa();
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: activeBody,
      bottomNavigationBar: _SeljukBottomNavBar(
        key: const ValueKey<String>('main_bottom_nav'),
        currentIndex: currentIndex,
        hasTopOverlay: topOverlay != null,
        items: <({KoIconType icon, String label})>[
          (icon: KoIconType.vakit, label: l10n.t('tabVakit')),
          (icon: KoIconType.alarm, label: l10n.t('tabAlarm')),
          (icon: KoIconType.days, label: l10n.t('tabDays')),
          (icon: KoIconType.games, label: l10n.t('tabGames')),
          (icon: KoIconType.qibla, label: l10n.t('tabQibla')),
          (icon: KoIconType.tasbih, label: l10n.t('tabTasbih')),
        ],
        onTap: (int index) {
          ref.read(topOverlayModeProvider.notifier).clear();
          ref.read(selectedTabProvider.notifier).select(index);
        },
      ),
    );
  }
}

/// 6 tek kelimelik alt sekme çubuğu — dar 360px + 1.30x yazı boyutunda sıfır taşma,
/// üstte Fecir Bakırı aktif sekme çizgisi ve 1.75px özel ikon seti.
class _SeljukBottomNavBar extends StatelessWidget {
  const _SeljukBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.hasTopOverlay,
    required this.items,
    required this.onTap,
  });

  final int currentIndex;
  final bool hasTopOverlay;
  final List<({KoIconType icon, String label})> items;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final Color copper =
        isDark ? AppColors.dawnCopperDark : AppColors.dawnCopper;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border(top: BorderSide(color: scheme.outline, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: List<Widget>.generate(items.length, (int i) {
              final ({KoIconType icon, String label}) item = items[i];
              final bool active = !hasTopOverlay && currentIndex == i;
              return Expanded(
                child: InkWell(
                  key: ValueKey<String>('bottom_nav_item_$i'),
                  onTap: () => onTap(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        height: 2.2,
                        width: active ? 24 : 0,
                        margin: const EdgeInsets.only(bottom: 5),
                        decoration: BoxDecoration(
                          color: copper,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      KoCustomIcon(
                        type: item.icon,
                        size: 21,
                        active: active,
                      ),
                      const SizedBox(height: 3),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            item.label,
                            maxLines: 1,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 10.5,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w500,
                              color: active
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _TopQuickPill extends StatelessWidget {
  const _TopQuickPill({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final KoIconType icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: active ? scheme.primary : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? scheme.primary : scheme.outline,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            KoCustomIcon(
              type: icon,
              size: 18,
              active: active,
              color: active ? scheme.onPrimary : scheme.primary,
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: active ? scheme.onPrimary : scheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DaysHubTab extends StatefulWidget {
  const _DaysHubTab({
    super.key,
    required this.todayPrayer,
    required this.cityName,
  });

  final DailyPrayerTimes? todayPrayer;
  final String cityName;

  @override
  State<_DaysHubTab> createState() => _DaysHubTabState();
}

class _DaysHubTabState extends State<_DaysHubTab> {
  int _section = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const <ButtonSegment<int>>[
                ButtonSegment<int>(
                  value: 0,
                  label: Text('Yaprak Takvim',
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                ButtonSegment<int>(
                  value: 1,
                  label: Text('Dini Günler',
                      maxLines: 1, overflow: TextOverflow.ellipsis),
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
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                  children: [
                    TearOffCalendarCard(
                      todayPrayer: widget.todayPrayer,
                      cityName: widget.cityName,
                    ),
                  ],
                )
              : const ReligiousDaysScreen(),
        ),
      ],
    );
  }
}

class _QiblaHubTab extends StatefulWidget {
  const _QiblaHubTab({super.key});

  @override
  State<_QiblaHubTab> createState() => _QiblaHubTabState();
}

class _QiblaHubTabState extends State<_QiblaHubTab> {
  int _section = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const <ButtonSegment<int>>[
                ButtonSegment<int>(
                  value: 0,
                  label: Text('Kıble Pusulası',
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                ButtonSegment<int>(
                  value: 1,
                  label: Text('Yakın Camiler',
                      maxLines: 1, overflow: TextOverflow.ellipsis),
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
              ? const QiblaCompassView()
              : const NearbyMosquesView(),
        ),
      ],
    );
  }
}

class _AlarmPreviewTab extends ConsumerWidget {
  const _AlarmPreviewTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final NotificationCenterState state = ref.watch(notificationCenterProvider);
    final ThemeData theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: SwitchListTile(
            title: Text('Ezan & Vakit Alarmları', style: theme.textTheme.titleSmall),
            subtitle: Text(
              '${state.scheduledCount} planlı bildirim',
              style: theme.textTheme.labelMedium,
            ),
            value: state.preferences.masterEnabled,
            onChanged: (bool v) => ref
                .read(notificationCenterProvider.notifier)
                .setMasterEnabled(v),
          ),
        ),
      ],
    );
  }
}

class _GamesPreviewTab extends StatelessWidget {
  const _GamesPreviewTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            title: const Text('Kıssa Tabu'),
            subtitle: const Text('105 Kartlık İslami Bilgi Oyunu'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const TabooGameScreen()),
            ),
          ),
        ),
      ],
    );
  }
}
