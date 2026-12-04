import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/notifications/notification_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/brand_logo.dart';
import '../daily_content/daily_contents_screen.dart';
import '../favorites/favorites_screen.dart';
import '../home/kissa_home_screen.dart';
import '../ready_messages/ready_messages_screen.dart';
import '../settings/settings_screen.dart';
import '../surahs/surah_list_screen.dart';
import '../taboo/taboo_game_screen.dart';
import 'worship_hub_screen.dart';

/// Aktif alt sekme indeksini tutan Riverpod Notifier (4 yalın sekme).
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

/// Günlük Okumalar (Kıssalar, Ayetler, Hadisler, Sözler), Hazır Mesajlar ve Kıssa Tabu çatısı.
class DailyAndMessagesHub extends StatefulWidget {
  const DailyAndMessagesHub({super.key});

  @override
  State<DailyAndMessagesHub> createState() => _DailyAndMessagesHubState();
}

class _DailyAndMessagesHubState extends State<DailyAndMessagesHub> {
  int _section = 0;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  key: const ValueKey<String>('daily_messages_segmented'),
                  showSelectedIcon: false,
                  segments: const <ButtonSegment<int>>[
                    ButtonSegment<int>(
                      value: 0,
                      label: Text(
                        'Günlük Okumalar',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment<int>(
                      value: 1,
                      label: Text(
                        'Hazır Mesajlar',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  selected: <int>{_section},
                  onSelectionChanged: (Set<int> selected) {
                    setState(() => _section = selected.first);
                  },
                ),
              ),
              const SizedBox(height: 8),
              // Sade tek satır Kıssa Tabu girişi (kalabalık kart/ikon yok)
              InkWell(
                key: const ValueKey<String>('open_taboo_game_banner'),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const TabooGameScreen(),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: scheme.outline),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Kıssa Tabu • 105 Kartlık İslami Bilgi Oyunu',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontFamily: AppTheme.displayFontFamily,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Oyna →',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.primary,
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
        Expanded(
          child: IndexedStack(
            index: _section,
            children: const <Widget>[
              DailyContentsScreen(
                key: ValueKey<String>('tab_daily_contents'),
              ),
              ReadyMessagesScreen(
                key: ValueKey<String>('tab_ready_messages'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Kıssadan Öğren — 4 yalın, yazısız, editoryal ana sekme kabuğu:
/// 0) Kıssadan Öğren (Bugün: Takvim Yaprağı, Günün Kıssası & Keşfet)
/// 1) Kur’an-ı Kerim (114 Sure Dizini)
/// 2) Okumalar (Ayet · Hadis · Söz · Kıssa · Hazır Mesajlar · Kıssa Tabu)
/// 3) Vakit & Kıble (Namaz Vakitleri · Seccade Kıble · Camiler · Zikir)
class MainShell extends ConsumerWidget {
  const MainShell({super.key});

  static const List<String> tabTitles = <String>[
    'Kıssadan Öğren',
    'Kur’an-ı Kerim',
    'Okumalar',
    'Vakit & Kıble',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<NotificationCenterState>(
      notificationCenterProvider,
      (_, _) {},
    );
    final int currentIndex = ref.watch(selectedTabProvider);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    final List<Widget> pages = <Widget>[
      KissaHomeScreen(
        key: const ValueKey<String>('tab_kissa_home'),
        onOpenWorshipTab: () => ref.read(selectedTabProvider.notifier).select(3),
        onOpenQuranTab: () => ref.read(selectedTabProvider.notifier).select(1),
      ),
      const SurahListScreen(
        key: ValueKey<String>('tab_surahs'),
      ),
      const DailyAndMessagesHub(
        key: ValueKey<String>('tab_daily_hub'),
      ),
      const WorshipHubScreen(
        key: ValueKey<String>('tab_worship_hub'),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 18,
        title: Row(
          children: [
            const BrandLogo(size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                tabTitles[currentIndex],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('quick_action_favorites'),
            tooltip: 'Favoriler',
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
            tooltip: 'Ayarlar',
            icon: const Icon(Icons.settings_outlined, size: 22),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SettingsScreen(),
                ),
              );
            },
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: IndexedStack(
        index: currentIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: scheme.outline, width: 1),
          ),
        ),
        child: BottomNavigationBar(
          key: const ValueKey<String>('main_bottom_nav'),
          currentIndex: currentIndex,
          showSelectedLabels: false,
          showUnselectedLabels: false,
          type: BottomNavigationBarType.fixed,
          iconSize: 24,
          onTap: (int index) =>
              ref.read(selectedTabProvider.notifier).select(index),
          items: const <BottomNavigationBarItem>[
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Bugün',
              tooltip: 'Bugün',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.menu_book_outlined),
              activeIcon: Icon(Icons.menu_book_rounded),
              label: 'Kur’an-ı Kerim',
              tooltip: 'Kur’an-ı Kerim',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.auto_stories_outlined),
              activeIcon: Icon(Icons.auto_stories_rounded),
              label: 'Okumalar',
              tooltip: 'Okumalar',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.explore_outlined),
              activeIcon: Icon(Icons.explore_rounded),
              label: 'Vakit & Kıble',
              tooltip: 'Vakit & Kıble',
            ),
          ],
        ),
      ),
    );
  }
}
