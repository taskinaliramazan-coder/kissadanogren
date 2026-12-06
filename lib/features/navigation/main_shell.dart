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
import '../explore/explore_hub_screen.dart';
import '../favorites/favorites_screen.dart';
import '../games/games_hub_screen.dart';
import '../home_vakit/home_vakit_screen.dart';
import '../prayer_times/prayer_times_models.dart';
import '../prayer_times/prayer_times_provider.dart';
import '../religious_days/religious_days_screen.dart';
import '../settings/settings_screen.dart';
import '../tasbih/tasbih_hub_screen.dart';
import 'worship_hub_screen.dart';

/// Aktif alt sekme indeksini tutan Riverpod Notifier (4 kesin sekme: 0..3).
/// 0: Vakit · 1: Keşfet · 2: Öğren & Oyna · 3: İbadet
class SelectedTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) {
    state = index.clamp(0, 3);
  }
}

final selectedTabProvider = NotifierProvider<SelectedTabNotifier, int>(
  SelectedTabNotifier.new,
);

/// Kıssadan Öğren — Faz 1: 4 Sekmeli `IndexedStack` Navigasyon İskeleti.
/// - Üstteki eski sabit "Kur'an | Kıssa" barı kaldırılmıştır.
/// - AppBar sağ üstte yalnızca `Favoriler` ve `Ayarlar` (dişli çark ikonu) bulunur.
/// - Alt menü 4 sekmeden oluşur: `Vakit`, `Keşfet`, `Öğren & Oyna`, `İbadet`.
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

  void _openExploreSubTab(int subTabIndex) {
    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
    ref.read(exploreSubTabProvider.notifier).select(subTabIndex);
    ref.read(selectedTabProvider.notifier).select(1);
  }

  void _openTasbihPage(AppL10n l10n) {
    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(l10n.t('worshipTasbihTitle'))),
          body: const SafeArea(child: TasbihHubScreen()),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<NotificationCenterState>(
      notificationCenterProvider,
      (_, _) {},
    );
    final int currentIndex = ref.watch(selectedTabProvider);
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
    final bool isDark = brightness == Brightness.dark;
    final Color favFg = AppColors.accentKissa.foreground(brightness);
    final Color favBg = AppColors.accentKissa.tint(brightness);
    final Color setFg = AppColors.accentVakit.foreground(brightness);
    final Color setBg = AppColors.accentVakit.tint(brightness);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 60,
        titleSpacing: AppTheme.pageHorizontalPadding,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkSoftSurface
                    : AppColors.lightSoftSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? AppColors.darkLine : AppColors.lightLine,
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
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 17.5,
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    greeting,
                    key: const ValueKey<String>('live_greeting_text'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: isDark
                          ? AppColors.darkAccent
                          : AppColors.aegeanPetrol,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: <Widget>[
          _HeaderIconAction(
            key: const ValueKey<String>('quick_action_favorites'),
            tooltip: l10n.t('favoritesTitle'),
            iconType: KoIconType.favorites,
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
          const SizedBox(width: 8),
          _HeaderIconAction(
            key: const ValueKey<String>('quick_action_settings'),
            tooltip: l10n.t('settingsTitle'),
            iconType: KoIconType.settings,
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
          const SizedBox(width: AppTheme.pageHorizontalPadding),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: IndexedStack(
          key: const ValueKey<String>('main_indexed_stack'),
          index: currentIndex,
          children: <Widget>[
            HomeVakitScreen(
              key: const ValueKey<String>('tab_vakit'),
              onOpenKissa: () => _openExploreSubTab(0),
              onOpenQuran: () => _openExploreSubTab(1),
              onOpenReflection: () => _openExploreSubTab(2),
              onOpenTasbih: () => _openTasbihPage(l10n),
            ),
            const ExploreHubScreen(key: ValueKey<String>('tab_explore')),
            const GamesHubScreen(key: ValueKey<String>('tab_games')),
            const WorshipHubScreen(key: ValueKey<String>('tab_worship')),
          ],
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const PersistentMiniPlayer(),
          _IznikBottomNavBar(
            key: const ValueKey<String>('main_bottom_nav'),
            currentIndex: currentIndex,
            items: <({KoIconType icon, String label, ModuleAccent accent})>[
              (
                icon: KoIconType.vakit,
                label: l10n.t('tabVakit'),
                accent: AppColors.accentVakit,
              ),
              (
                icon: KoIconType.explore,
                label: l10n.t('tabExplore'),
                accent: AppColors.accentQuran,
              ),
              (
                icon: KoIconType.learnPlay,
                label: l10n.t('tabLearnPlay'),
                accent: AppColors.accentGames,
              ),
              (
                icon: KoIconType.worship,
                label: l10n.t('tabWorship'),
                accent: AppColors.accentQibla,
              ),
            ],
            onTap: (int index) {
              ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
              ref.read(selectedTabProvider.notifier).select(index);
            },
          ),
        ],
      ),
    );
  }
}

class _HeaderIconAction extends StatelessWidget {
  const _HeaderIconAction({
    super.key,
    required this.tooltip,
    required this.iconType,
    required this.foreground,
    required this.background,
    required this.onTap,
  });

  final String tooltip;
  final KoIconType iconType;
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
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: foreground.withValues(alpha: 0.20),
              ),
            ),
            alignment: Alignment.center,
            child: KoCustomIcon(
              type: iconType,
              size: 20,
              color: foreground,
            ),
          ),
        ),
      ),
    );
  }
}

/// 4 sekmeli, RTL ve büyük sistem yazı boyutuna (1.30x / DE) dayanıklı alt navigasyon barı.
class _IznikBottomNavBar extends StatelessWidget {
  const _IznikBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.items,
    required this.onTap,
  });

  final int currentIndex;
  final List<({KoIconType icon, String label, ModuleAccent accent})> items;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 14, 10),
        child: Container(
          height: 66,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: isDark ? AppColors.nightCard : AppColors.cardSurface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isDark ? AppColors.darkLine : AppColors.lightLine,
              width: 1,
            ),
            boxShadow: AppShadows.floatingNav(brightness),
          ),
          child: Row(
            children: List<Widget>.generate(items.length, (int i) {
              final ({KoIconType icon, String label, ModuleAccent accent}) item =
                  items[i];
              final bool active = currentIndex == i;
              final Color activeBg = isDark
                  ? AppColors.darkSoftSurface
                  : item.accent.tint(brightness);
              final Color activeFg = isDark
                  ? AppColors.darkAccent
                  : item.accent.foreground(brightness);

              return Expanded(
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: ValueKey<String>('bottom_nav_item_$i'),
                    onTap: () => onTap(i),
                    borderRadius: BorderRadius.circular(16),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: active ? activeBg : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: active
                              ? activeFg.withValues(alpha: 0.24)
                              : Colors.transparent,
                          width: 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          KoCustomIcon(
                            type: item.icon,
                            size: 21,
                            active: active,
                            color: active
                                ? activeFg
                                : scheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 3),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontSize: 11,
                                  fontWeight: active
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: active
                                      ? activeFg
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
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
