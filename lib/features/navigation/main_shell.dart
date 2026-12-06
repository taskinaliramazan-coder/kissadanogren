import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/notifications/notification_provider.dart';
import '../../core/services/remote_sync_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/time/clock_provider.dart';
import '../../core/widgets/brand_logo.dart';
import '../../core/widgets/custom_icons.dart';
import '../../core/widgets/persistent_mini_player.dart';
import '../alarm/alarm_hub_screen.dart';
import '../calendar_leaf/tear_off_calendar_card.dart';
import '../favorites/favorites_screen.dart';
import '../games/games_hub_screen.dart';
import '../home_vakit/home_vakit_screen.dart';
import '../kissa/kissa_library_screen.dart';
import '../mosques/nearby_mosques_view.dart';
import '../prayer_times/prayer_times_models.dart';
import '../prayer_times/prayer_times_provider.dart';
import '../qibla/qibla_compass_view.dart';
import '../religious_days/religious_days_screen.dart';
import '../settings/settings_screen.dart';
import '../surahs/surah_list_screen.dart';
import '../tasbih/tasbih_hub_screen.dart';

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

/// Kıssadan Öğren — Zenginleştirilmiş ve Nizami Navigasyon İskeleti:
/// - Üst Başlık: Zarif çerçeveli marka sembolü, Fraunces marka adı, vakte duyarlı canlı selamlama,
///   sağda renkli yumuşak ikon rozetleriyle Favoriler ve Ayarlar.
/// - Üst Hızlı Kartlar: Zümrüt tonlu `Kur'an` ve Safran-Amber tonlu `Kıssa` seçici.
/// - Yüzen Çoklu-Vurgu Alt Menü: Her sekmenin kendi uyumlu mücevher-pastel renginde aktif kapsülü.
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
    final Brightness brightness = theme.brightness;
    final Color favFg = AppColors.accentKissa.foreground(brightness);
    final Color favBg = AppColors.accentKissa.tint(brightness);
    final Color setFg = AppColors.accentVakit.foreground(brightness);
    final Color setBg = AppColors.accentVakit.tint(brightness);

    final List<Widget> bottomPages = <Widget>[
      HomeVakitScreen(
        key: const ValueKey<String>('tab_vakit'),
        onOpenKissa: () => ref.read(topOverlayModeProvider.notifier).openKissa(),
        onOpenQuran: () => ref.read(topOverlayModeProvider.notifier).openQuran(),
        onOpenTasbih: () {
          ref.read(topOverlayModeProvider.notifier).clear();
          ref.read(selectedTabProvider.notifier).select(5);
        },
        onOpenAlarm: () {
          ref.read(topOverlayModeProvider.notifier).clear();
          ref.read(selectedTabProvider.notifier).select(1);
        },
        onOpenQibla: () {
          ref.read(topOverlayModeProvider.notifier).clear();
          ref.read(selectedTabProvider.notifier).select(4);
        },
      ),
      const AlarmHubScreen(key: ValueKey<String>('tab_alarm')),
      _DaysHubTab(
        key: const ValueKey<String>('tab_days'),
        todayPrayer: todayPrayer,
        cityName: prayerState.city.name,
      ),
      const GamesHubScreen(key: ValueKey<String>('tab_games')),
      const _QiblaHubTab(key: ValueKey<String>('tab_qibla')),
      const TasbihHubScreen(
        key: ValueKey<String>('tab_tasbih'),
      ),
    ];

    Widget activeBody;
    if (topOverlay == 0) {
      activeBody = const SurahListScreen(
        key: ValueKey<String>('top_screen_quran'),
      );
    } else if (topOverlay == 1) {
      activeBody = const KissaLibraryScreen(
        key: ValueKey<String>('top_screen_kissa'),
      );
    } else {
      activeBody = bottomPages[currentIndex];
    }

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 58,
        titleSpacing: 14,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.accentVakit.tint(brightness),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.accentVakit
                      .foreground(brightness)
                      .withValues(alpha: 0.20),
                ),
              ),
              alignment: Alignment.center,
              child: const BrandLogo(size: 24),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.t('appName'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontFamily: AppTheme.displayFontFamily,
                      fontWeight: FontWeight.w700,
                      height: 1.12,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    greeting,
                    key: const ValueKey<String>('live_greeting_text'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.accentAlarm.foreground(brightness),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: <Widget>[
          _HeaderAccentAction(
            key: const ValueKey<String>('quick_action_favorites'),
            tooltip: l10n.t('favoritesTitle'),
            icon: Icons.bookmark_rounded,
            foreground: favFg,
            background: favBg,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const FavoritesScreen(),
                ),
              );
            },
          ),
          const SizedBox(width: 6),
          _HeaderAccentAction(
            key: const ValueKey<String>('quick_action_settings'),
            tooltip: l10n.t('settingsTitle'),
            icon: Icons.tune_rounded,
            foreground: setFg,
            background: setBg,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SettingsScreen(),
                ),
              );
            },
          ),
          const SizedBox(width: 12),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: Row(
              children: [
                Expanded(
                  child: _TopQuickPill(
                    key: const ValueKey<String>('top_pill_quran'),
                    icon: KoIconType.quran,
                    label: l10n.t('pillQuran'),
                    accent: AppColors.accentQuran,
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
                const SizedBox(width: 10),
                Expanded(
                  child: _TopQuickPill(
                    key: const ValueKey<String>('top_pill_kissa'),
                    icon: KoIconType.kissa,
                    label: l10n.t('pillKissa'),
                    accent: AppColors.accentKissa,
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
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const PersistentMiniPlayer(),
          _SeljukBottomNavBar(
            key: const ValueKey<String>('main_bottom_nav'),
            currentIndex: currentIndex,
            hasTopOverlay: topOverlay != null,
            items: <({KoIconType icon, String label, ModuleAccent accent})>[
              (
                icon: KoIconType.vakit,
                label: l10n.t('tabVakit'),
                accent: AppColors.accentVakit,
              ),
              (
                icon: KoIconType.alarm,
                label: l10n.t('tabAlarm'),
                accent: AppColors.accentAlarm,
              ),
              (
                icon: KoIconType.days,
                label: l10n.t('tabDays'),
                accent: AppColors.accentDays,
              ),
              (
                icon: KoIconType.games,
                label: l10n.t('tabGames'),
                accent: AppColors.accentGames,
              ),
              (
                icon: KoIconType.qibla,
                label: l10n.t('tabQibla'),
                accent: AppColors.accentQibla,
              ),
              (
                icon: KoIconType.tasbih,
                label: l10n.t('tabTasbih'),
                accent: AppColors.accentTasbih,
              ),
            ],
            onTap: (int index) {
              ref.read(topOverlayModeProvider.notifier).clear();
              ref.read(selectedTabProvider.notifier).select(index);
            },
          ),
        ],
      ),
    );
  }
}

class _HeaderAccentAction extends StatelessWidget {
  const _HeaderAccentAction({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.foreground,
    required this.background,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final Color foreground;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: foreground.withValues(alpha: 0.22),
              ),
            ),
            child: Icon(icon, size: 19, color: foreground),
          ),
        ),
      ),
    );
  }
}

/// Yüzen çoklu-vurgulu alt menü — her sekmenin kendi uyumlu mücevher-pastel kapsülü,
/// yumuşak katmanlı gölge ve 360px + 1.30x yazı boyutunda sıfır taşma garantisi.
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
  final List<({KoIconType icon, String label, ModuleAccent accent})> items;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Brightness brightness = theme.brightness;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: scheme.outline, width: 1),
            boxShadow: AppShadows.floatingNav(brightness),
          ),
          child: Row(
            children: List<Widget>.generate(items.length, (int i) {
              final ({KoIconType icon, String label, ModuleAccent accent}) item =
                  items[i];
              final bool active = !hasTopOverlay && currentIndex == i;
              final Color accentFg = item.accent.foreground(brightness);
              final Color accentBg = item.accent.tint(brightness);

              return Expanded(
                child: InkWell(
                  key: ValueKey<String>('bottom_nav_item_$i'),
                  onTap: () => onTap(i),
                  borderRadius: BorderRadius.circular(16),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: active ? accentBg : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: active
                            ? accentFg.withValues(alpha: 0.28)
                            : Colors.transparent,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        KoCustomIcon(
                          type: item.icon,
                          size: 20,
                          active: active,
                          color: active
                              ? accentFg
                              : scheme.onSurfaceVariant.withValues(alpha: 0.85),
                        ),
                        const SizedBox(height: 3),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 1),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              item.label,
                              maxLines: 1,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 10.5,
                                fontWeight:
                                    active ? FontWeight.w800 : FontWeight.w600,
                                color: active
                                    ? accentFg
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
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
    required this.accent,
    required this.active,
    required this.onTap,
  });

  final KoIconType icon;
  final String label;
  final ModuleAccent accent;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;
    final Color fg = accent.foreground(brightness);
    final Color tint = accent.tint(brightness);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: active ? fg : tint,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: active ? fg : fg.withValues(alpha: isDark ? 0.35 : 0.24),
              width: active ? 1.2 : 1,
            ),
            boxShadow: active ? AppShadows.softCard(brightness) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: active
                      ? Colors.white.withValues(alpha: 0.18)
                      : fg.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: KoCustomIcon(
                  type: icon,
                  size: 16,
                  active: false,
                  color: active
                      ? (isDark ? AppColors.nightGround : AppColors.ivoryCard)
                      : fg,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: active
                        ? (isDark ? AppColors.nightGround : AppColors.ivoryCard)
                        : fg,
                    fontWeight: FontWeight.w700,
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
              : const ReligiousDaysScreen(embedded: true),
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
