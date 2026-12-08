import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/navigation/deep_link_router.dart';
import '../../core/notifications/notification_deep_link.dart';
import '../../core/notifications/notification_provider.dart';
import '../../core/services/content_repository.dart';
import '../../core/services/remote_sync_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_visual_kit.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../core/widgets/pattern_painters.dart';
import '../../core/widgets/persistent_mini_player.dart';
import '../explore/explore_hub_screen.dart';
import '../favorites/favorites_screen.dart';
import '../friday_messages/friday_messages_screen.dart';
import '../games/games_hub_screen.dart';
import '../home_vakit/home_vakit_screen.dart';
import '../kissa/kissa_library_screen.dart';
import '../library/ilim_kutuphanesi_screen.dart';
import '../qibla/qibla_mosques_tab.dart';
import '../settings/settings_screen.dart';
import '../surahs/surah_list_screen.dart';
import '../tasbih/tasbih_controller.dart';
import '../tasbih/tasbih_hub_screen.dart';
import '../tools/goodness_garden_screen.dart';
import 'worship_hub_screen.dart';

/// Aktif alt sekme indeksini tutan Riverpod Notifier (5 sekme: 0..4):
/// 0: Vakit · 1: Keşfet · 2: Kıble (merkez yükseltilmiş pusula) · 3: Oyunlar · 4: İbadet
class SelectedTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) {
    state = index.clamp(0, 4);
  }
}

final selectedTabProvider = NotifierProvider<SelectedTabNotifier, int>(
  SelectedTabNotifier.new,
);

/// Kıssadan Öğren — 5 Sekmeli Yüzen Buzlu Cam Alt Menü (`IndexedStack`).
/// - `Vakit` | `Keşfet` | `Kıble` (ortada hafif yükseltilmiş belirgin pusula dairesi) | `Oyunlar` | `İbadet`
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future<void>.microtask(() {
      try {
        ref.read(remoteSyncServiceProvider).syncChangedModules();
        final ContentRepository repo = ref.read(contentRepositoryProvider);
        repo.syncFromGitHubPages();
        repo.syncSocialFeed();
      } catch (_) {}
      try {
        ref
            .read(tasbihControllerProvider.notifier)
            .absorbPendingWidgetIncrements();
      } catch (_) {}
      final NotificationDeepLink? pending =
          ref.read(notificationDeepLinkProvider);
      if (pending != null && mounted) {
        _handleDeepLink(pending);
      }
      final AppDeepLinkRoute? pendingWidgetLink = ref.read(appDeepLinkProvider);
      if (pendingWidgetLink != null && pendingWidgetLink.isValid && mounted) {
        _handleWidgetDeepLink(pendingWidgetLink);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      try {
        ref
            .read(tasbihControllerProvider.notifier)
            .absorbPendingWidgetIncrements();
      } catch (_) {}
    }
  }

  void _handleWidgetDeepLink(AppDeepLinkRoute route) {
    ref.read(appDeepLinkProvider.notifier).consume();
    if (!mounted || !route.isValid) return;
    final AppL10n l10n = AppL10n(ref.read(appLanguageProvider));
    switch (route.target) {
      case AppDeepLinkTarget.vakit:
        ref.read(selectedTabProvider.notifier).select(0);
      case AppDeepLinkTarget.quran:
        _openQuranLibrary(l10n);
      case AppDeepLinkTarget.kissaToday:
        _openKissaLibrary(l10n);
      case AppDeepLinkTarget.tasbih:
        _openTasbihPage(l10n);
      case AppDeepLinkTarget.garden:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const GoodnessGardenScreen(),
          ),
        );
      case AppDeepLinkTarget.qibla:
        ref.read(qiblaSectionProvider.notifier).select(QiblaMosquesSection.qibla);
        ref.read(selectedTabProvider.notifier).select(2);
      case AppDeepLinkTarget.unknown:
        break;
    }
  }

  Future<void> _handleDeepLink(NotificationDeepLink link) async {
    ref.read(notificationDeepLinkProvider.notifier).consume();
    if (!mounted) return;
    switch (link.kind) {
      case NotificationDeepLinkKind.externalSocial:
        final bool opened = await link.launchExternalIfSafe();
        if (!opened && mounted) {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  const IlimKutuphanesiScreen(highlightNewReleases: true),
            ),
          );
        }
      case NotificationDeepLinkKind.libraryNewReleases:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                const IlimKutuphanesiScreen(highlightNewReleases: true),
          ),
        );
      case NotificationDeepLinkKind.fridayMessages:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const FridayMessagesScreen(),
          ),
        );
      case NotificationDeepLinkKind.prayerTimes:
        ref.read(selectedTabProvider.notifier).select(0);
      case NotificationDeepLinkKind.none:
        break;
    }
  }

  void _openKissaLibrary(AppL10n l10n) {
    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(l10n.t('exploreKissalar'))),
          body: const SafeArea(child: KissaLibraryScreen()),
          bottomNavigationBar: const PersistentMiniPlayer(),
        ),
      ),
    );
  }

  void _openQuranLibrary(AppL10n l10n) {
    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(l10n.t('exploreQuran'))),
          body: const SafeArea(child: SurahListScreen()),
          bottomNavigationBar: const PersistentMiniPlayer(),
        ),
      ),
    );
  }

  void _openReflectionPage() {
    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ReflectionMoodScreen(),
      ),
    );
  }

  void _openNearbyMosques() {
    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
    ref.read(qiblaSectionProvider.notifier).select(QiblaMosquesSection.mosques);
    ref.read(selectedTabProvider.notifier).select(2);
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
    ref.listen<NotificationDeepLink?>(
      notificationDeepLinkProvider,
      (_, NotificationDeepLink? next) {
        if (next != null && mounted) {
          Future<void>.microtask(() => _handleDeepLink(next));
        }
      },
    );
    ref.listen<AppDeepLinkRoute?>(
      appDeepLinkProvider,
      (_, AppDeepLinkRoute? next) {
        if (next != null && next.isValid && mounted) {
          Future<void>.microtask(() => _handleWidgetDeepLink(next));
        }
      },
    );
    final int currentIndex = ref.watch(selectedTabProvider);
    final AppLanguage lang = ref.watch(appLanguageProvider);
    final AppL10n l10n = AppL10n(lang);

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        key: const ValueKey<String>('main_indexed_stack'),
        index: currentIndex,
        children: <Widget>[
          HomeVakitScreen(
            key: const ValueKey<String>('tab_vakit'),
            onOpenKissa: () => _openKissaLibrary(l10n),
            onOpenQuran: () => _openQuranLibrary(l10n),
            onOpenReflection: _openReflectionPage,
            onOpenMosques: _openNearbyMosques,
            onOpenTasbih: () => _openTasbihPage(l10n),
          ),
          const _AtmosphericTabShell(
            key: ValueKey<String>('tab_explore'),
            child: ExploreHubScreen(),
          ),
          const _AtmosphericTabShell(
            key: ValueKey<String>('tab_qibla'),
            child: QiblaMosquesTab(),
          ),
          _SecondaryTabChrome(
            key: const ValueKey<String>('tab_games'),
            title: l10n.t('tabGamesShort'),
            l10n: l10n,
            child: const GamesHubScreen(),
          ),
          _SecondaryTabChrome(
            key: const ValueKey<String>('tab_worship'),
            title: l10n.t('tabWorship'),
            l10n: l10n,
            child: const WorshipHubScreen(),
          ),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const PersistentMiniPlayer(),
          _FloatingFrostedNavBar(
            key: const ValueKey<String>('main_bottom_nav'),
            currentIndex: currentIndex,
            items: <({PremiumIconId icon, String label, bool isCenter})>[
              (
                icon: PremiumIconId.navVakit,
                label: l10n.t('tabVakit'),
                isCenter: false,
              ),
              (
                icon: PremiumIconId.navKesfet,
                label: l10n.t('tabExplore'),
                isCenter: false,
              ),
              (
                icon: PremiumIconId.navKible,
                label: l10n.t('tabQibla'),
                isCenter: true,
              ),
              (
                icon: PremiumIconId.navOyunlar,
                label: l10n.t('tabGamesShort'),
                isCenter: false,
              ),
              (
                icon: PremiumIconId.navIbadet,
                label: l10n.t('tabWorship'),
                isCenter: false,
              ),
            ],
            onTap: (int index) {
              HapticFeedback.selectionClick();
              ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
              ref.read(selectedTabProvider.notifier).select(index);
            },
          ),
        ],
      ),
    );
  }
}

/// Kendi özel üst başlığına sahip ana sekmeler (`Keşfet`, `Kıble`) için
/// atmosferik zemin ve yüzen alt menü alt boşluğu kapsayıcısı.
class _AtmosphericTabShell extends StatelessWidget {
  const _AtmosphericTabShell({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return AmbientGeometricBackdrop(
      patternOpacity: isDark ? 0.052 : 0.048,
      child: SafeArea(
        bottom: false,
        child: child,
      ),
    );
  }
}

/// Paylaşımlı üst başlıklı ana sekmeler (`Oyunlar`, `İbadet`) için
/// sakin atmosferik zemin, çerçevesiz üst başlık ve yüzen alt bar alt boşluğu.
class _SecondaryTabChrome extends StatelessWidget {
  const _SecondaryTabChrome({
    super.key,
    required this.title,
    required this.l10n,
    required this.child,
  });

  final String title;
  final AppL10n l10n;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;

    return AmbientGeometricBackdrop(
      patternOpacity: isDark ? 0.052 : 0.048,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppTheme.pageHorizontalPadding,
                10,
                AppTheme.pageHorizontalPadding,
                4,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: l10n.t('favoritesTitle'),
                    child: AppTactileScale(
                      key: const ValueKey<String>('quick_action_favorites'),
                      borderRadius: 99,
                      pressedScale: 0.92,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const FavoritesScreen(),
                          ),
                        );
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDark
                              ? AppColors.darkSoftSurface.withValues(alpha: 0.85)
                              : AppColors.cardSurface.withValues(alpha: 0.92),
                          boxShadow: AppShadows.softCard(brightness),
                        ),
                        alignment: Alignment.center,
                        child: const PremiumIcon(
                          PremiumIconId.kaydedilenler,
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: l10n.t('settingsTitle'),
                    child: AppTactileScale(
                      key: const ValueKey<String>('quick_action_settings'),
                      borderRadius: 99,
                      pressedScale: 0.92,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SettingsScreen(),
                          ),
                        );
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDark
                              ? AppColors.darkSoftSurface.withValues(alpha: 0.85)
                              : AppColors.cardSurface.withValues(alpha: 0.92),
                          boxShadow: AppShadows.softCard(brightness),
                        ),
                        alignment: Alignment.center,
                        child: const PremiumIcon(
                          PremiumIconId.ayarlar,
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

/// Referans görsellerdeki 5 sekmeli havada duran (`floating frosted pill`) alt menü:
/// `Vakit` | `Keşfet` | `Kıble` (merkez yükseltilmiş pusula) | `Oyunlar` | `İbadet`
class _FloatingFrostedNavBar extends StatelessWidget {
  const _FloatingFrostedNavBar({
    super.key,
    required this.currentIndex,
    required this.items,
    required this.onTap,
  });

  final int currentIndex;
  final List<({PremiumIconId icon, String label, bool isCenter})> items;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        child: SizedBox(
          height: 78,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              // Ana buzlu cam kapsül
              Container(
                height: 66,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: AppShadows.floatingNav(brightness),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkGlassSurface
                            : AppColors.lightGlassSurface,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        children: [
                          for (int i = 0; i < items.length; i++)
                            Expanded(
                              child: items[i].isCenter
                                  ? const SizedBox.shrink()
                                  : _SideFloatingNavItem(
                                      key: ValueKey<String>(
                                        'bottom_nav_item_$i',
                                      ),
                                      icon: items[i].icon,
                                      label: items[i].label,
                                      selected: currentIndex == i,
                                      onTap: () => onTap(i),
                                    ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Merkezde hafif yükseltilmiş belirgin Kıble pusula dairesi (Tab 2)
              Positioned(
                top: 0,
                child: _CenterQiblaNavItem(
                  key: const ValueKey<String>('bottom_nav_item_2'),
                  label: items[2].label,
                  selected: currentIndex == 2,
                  onTap: () => onTap(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SideFloatingNavItem extends StatelessWidget {
  const _SideFloatingNavItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final PremiumIconId icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppColorTokens tokens = AppColorTokens.of(context);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: AppTactileScale(
        onTap: onTap,
        borderRadius: 22,
        pressedScale: 0.93,
        enableHaptic: false,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          height: 54,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
          decoration: BoxDecoration(
            gradient: selected ? tokens.primaryLinearGradient : null,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PremiumIcon(
                icon,
                size: selected ? 26 : 24,
                muted: !selected,
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10.5,
                    height: 1.1,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? tokens.onAccent : tokens.textSecondary,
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

class _CenterQiblaNavItem extends StatelessWidget {
  const _CenterQiblaNavItem({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppColorTokens tokens = AppColorTokens.of(context);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: AppTactileScale(
        onTap: onTap,
        borderRadius: 32,
        pressedScale: 0.92,
        enableHaptic: false,
        child: SizedBox(
          width: 68,
          height: 76,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: tokens.primaryLinearGradient,
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: tokens.accentStart.withValues(
                        alpha: selected ? 0.44 : 0.26,
                      ),
                      blurRadius: selected ? 18 : 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected
                        ? Colors.white.withValues(alpha: 0.14)
                        : Colors.transparent,
                  ),
                  alignment: Alignment.center,
                  child: const PremiumIcon(
                    PremiumIconId.navKible,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10.5,
                    height: 1.1,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected
                        ? tokens.accentStart
                        : tokens.textSecondary,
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
