import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/notifications/notification_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/brand_logo.dart';
import '../daily_content/daily_contents_screen.dart';
import '../favorites/favorites_screen.dart';
import '../prayer_times/prayer_times_screen.dart';
import '../qibla/qibla_mosques_tab.dart';
import '../ready_messages/ready_messages_screen.dart';
import '../religious_days/religious_days_screen.dart';
import '../settings/settings_screen.dart';
import '../surahs/surah_list_screen.dart';
import '../taboo/taboo_game_screen.dart';
import '../tasbih/tasbih_screen.dart';

/// Aktif alt sekme indeksini tutan Riverpod Notifier (5 sekme).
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

/// Günlük İçerikler ve Hazır Mesajları tek bir derli toplu sekmede birleştiren görünüm.
class DailyAndMessagesHub extends StatefulWidget {
  const DailyAndMessagesHub({super.key});

  @override
  State<DailyAndMessagesHub> createState() => _DailyAndMessagesHubState();
}

class _DailyAndMessagesHubState extends State<DailyAndMessagesHub> {
  int _section = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
          child: Column(
            children: [
              // Öne çıkan "Kıssa Tabu" İslami Bilgi Oyunu şeridi
              InkWell(
                key: const ValueKey<String>('open_taboo_game_banner'),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const TabooGameScreen(),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.darkCard
                        : AppColors.lightCream,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.champagneGold.withValues(alpha: 0.65),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.style_outlined,
                        size: 20,
                        color: AppColors.champagneGold,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Kıssa Tabu • İslami Bilgi Oyunu (105 Kart)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.labelLarge?.copyWith(
                                    fontFamily: AppTheme.displayFontFamily,
                                  ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Oyna →',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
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

/// Kıssadan Öğren 5 ikonlu (yazısız) minimal ana navigasyon kabuğu:
/// 0) Ana Sayfa (Vakitler & Günlük Akış)
/// 1) Kıble & Camiler
/// 2) Sureler (114 Sure)
/// 3) Zikirmatik
/// 4) Günlük İçerikler & Hazır Mesajlar
class MainShell extends ConsumerWidget {
  const MainShell({super.key});

  static const List<String> tabTitles = <String>[
    'Kıssadan Öğren',
    'Kıble & Camiler',
    'Sureler',
    'Zikirmatik',
    'Günlük Okumalar',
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

    const List<Widget> pages = <Widget>[
      PrayerTimesScreen(
        key: ValueKey<String>('tab_prayer_times'),
      ),
      QiblaMosquesTab(
        key: ValueKey<String>('tab_qibla_mosques'),
      ),
      SurahListScreen(
        key: ValueKey<String>('tab_surahs'),
      ),
      TasbihScreen(
        key: ValueKey<String>('tab_tasbih'),
        embedded: true,
      ),
      DailyAndMessagesHub(
        key: ValueKey<String>('tab_daily_hub'),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            const BrandLogo(size: 26),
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
            key: const ValueKey<String>('quick_action_religious_days'),
            tooltip: 'Dini Gün ve Geceler',
            icon: const Icon(Icons.nights_stay_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ReligiousDaysScreen(),
                ),
              );
            },
          ),
          IconButton(
            key: const ValueKey<String>('quick_action_favorites'),
            tooltip: 'Favoriler',
            icon: const Icon(Icons.bookmark_outline_rounded),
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
            icon: const Icon(Icons.settings_outlined),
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
          iconSize: 25,
          onTap: (int index) =>
              ref.read(selectedTabProvider.notifier).select(index),
          items: const <BottomNavigationBarItem>[
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Ana Sayfa',
              tooltip: 'Ana Sayfa',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.explore_outlined),
              activeIcon: Icon(Icons.explore_rounded),
              label: 'Kıble & Camiler',
              tooltip: 'Kıble & Camiler',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.menu_book_outlined),
              activeIcon: Icon(Icons.menu_book_rounded),
              label: 'Sureler',
              tooltip: 'Sureler',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.grain_rounded),
              activeIcon: Icon(Icons.toll_rounded),
              label: 'Zikirmatik',
              tooltip: 'Zikirmatik',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.auto_stories_outlined),
              activeIcon: Icon(Icons.auto_stories_rounded),
              label: 'Günlük Okumalar',
              tooltip: 'Günlük Okumalar ve Mesajlar',
            ),
          ],
        ),
      ),
    );
  }
}
