import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/audio_player_service.dart';
import '../../core/sharing/share_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/time/clock_provider.dart';
import '../calendar_leaf/tear_off_calendar_card.dart';
import '../daily_content/content_models.dart';
import '../daily_content/daily_content_provider.dart';
import '../favorites/favorites_provider.dart';
import '../prayer_times/prayer_times_models.dart';
import '../prayer_times/prayer_times_provider.dart';
import '../prayer_times/prayer_times_screen.dart' show buildTimeGreeting;
import '../prayers_duas/duas_and_adhan_screen.dart';
import '../qada/qada_tracker_screen.dart';
import '../religious_days/religious_days_screen.dart';
import '../streak/spiritual_streak_provider.dart';
import '../taboo/taboo_game_screen.dart';

/// Kıssadan Öğren ana ekranı — adıyla bütünleşik, sade ve editoryal akış:
/// - Üstte tek satır selamlama + şehir & sıradaki vakit özeti
/// - Başrolde yalın kağıt estetiğinde Yırtmalı Takvim Yaprağı
/// - Günün Kıssası (sesli dinleme + kaydet/paylaş) ve Günün Ayeti
/// - Desen ve ikon kalabalığı olmadan ince çizgili Keşfet listesi (Kıssa Tabu, Dualar, Kaza, Dini Günler)
class KissaHomeScreen extends ConsumerStatefulWidget {
  const KissaHomeScreen({
    super.key,
    this.onOpenWorshipTab,
    this.onOpenQuranTab,
  });

  final VoidCallback? onOpenWorshipTab;
  final VoidCallback? onOpenQuranTab;

  @override
  ConsumerState<KissaHomeScreen> createState() => _KissaHomeScreenState();
}

class _KissaHomeScreenState extends ConsumerState<KissaHomeScreen> {
  String? _playingId;

  @override
  void dispose() {
    if (_playingId != null) {
      ref.read(contentAudioServiceProvider).stop();
    }
    super.dispose();
  }

  Future<void> _toggleListen(DailyContentItem item) async {
    final ContentAudioService audio = ref.read(contentAudioServiceProvider);
    if (_playingId == item.contentId) {
      await audio.stop();
      if (mounted) setState(() => _playingId = null);
      return;
    }
    audio.setOnCompleted(() {
      if (mounted && _playingId == item.contentId) {
        setState(() => _playingId = null);
      }
    });
    setState(() => _playingId = item.contentId);
    final AudioPlayMode mode = await audio.playContent(
      audioAsset: item.effectiveAudioAsset,
      audioUrl: item.audioUrl,
      fallbackText: item.spokenNarrationText,
    );
    if (item.type == DailyContentType.kissa) {
      ref
          .read(spiritualStreakProvider.notifier)
          .recordActivity(SpiritualActivity.kissaRead);
    }
    if (!mounted) return;
    if (mode == AudioPlayMode.unavailable) {
      setState(() => _playingId = null);
    }
  }

  Future<void> _toggleFavorite(DailyContentItem item) async {
    final FavoriteItemType favType = switch (item.type) {
      DailyContentType.ayet => FavoriteItemType.ayet,
      DailyContentType.hadis => FavoriteItemType.hadis,
      DailyContentType.soz => FavoriteItemType.soz,
      DailyContentType.kissa => FavoriteItemType.kissa,
    };
    final bool saved =
        await ref.read(favoritesControllerProvider.notifier).toggleFavorite(
              itemId: item.contentId,
              itemType: favType,
              title: item.title,
              body: item.body,
              sourceRef: item.sourceRef,
            );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(duration: const Duration(seconds: 2), 
          content: Text(
            saved ? 'Favorilerime kaydedildi' : 'Favorilerden çıkarıldı',
          ),
        ),
      );
  }

  Future<void> _shareText(DailyContentItem item) async {
    await ref.read(contentShareServiceProvider).shareText(
          text: item.formattedShareText,
          subject: '${item.type.label} — ${item.title}',
        );
  }

  @override
  Widget build(BuildContext context) {
    final PrayerTimesState prayerState =
        ref.watch(prayerTimesControllerProvider);
    final DailyContentState dailyState =
        ref.watch(dailyContentControllerProvider);
    final FavoritesState favorites = ref.watch(favoritesControllerProvider);
    final SpiritualStreakState streak = ref.watch(spiritualStreakProvider);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final DateTime now = ref.read(clockProvider)();
    final ({String greeting, String wish}) greetingData =
        buildTimeGreeting(now);

    final DailyPrayerTimes? todayPrayer = prayerState.bundle?.today;
    final NextPrayerInfo? nextInfo = todayPrayer != null
        ? calculateNextPrayerInfo(
            today: todayPrayer,
            now: now,
            tomorrow: prayerState.bundle?.tomorrow,
          )
        : null;

    final List<DailyContentItem> dayItems = dailyState.activeDateItems;
    final DailyContentItem? kissaItem = dayItems
        .where((DailyContentItem i) => i.type == DailyContentType.kissa)
        .firstOrNull;
    final DailyContentItem? ayetItem = dayItems
        .where((DailyContentItem i) => i.type == DailyContentType.ayet)
        .firstOrNull;
    final DailyContentItem? hadisItem = dayItems
        .where((DailyContentItem i) => i.type == DailyContentType.hadis)
        .firstOrNull;

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(dailyContentControllerProvider.notifier).refresh();
        await ref.read(prayerTimesControllerProvider.notifier).refresh();
      },
      child: ListView(
        key: const ValueKey<String>('kissa_home_list'),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          // 1) Üst sakin selamlama + tek satır vakit özeti
          InkWell(
            key: const ValueKey<String>('home_prayer_summary_strip'),
            onTap: widget.onOpenWorshipTab,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          greetingData.greeting,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontFamily: AppTheme.displayFontFamily,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          nextInfo != null
                              ? '${prayerState.city.name} • ${nextInfo.nextPrayer.turkishLabel} vaktine ${nextInfo.formattedRemaining}'
                              : '${prayerState.city.name} • ${greetingData.wish}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium,
                        ),
                      ],
                    ),
                  ),
                  if (nextInfo != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      '${nextInfo.nextPrayerDateTime.hour.toString().padLeft(2, '0')}:${nextInfo.nextPrayerDateTime.minute.toString().padLeft(2, '0')}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: scheme.primary,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const Divider(height: 20),

          // 2) Başrol: Sade kağıt estetiğinde Yırtmalı Takvim Yaprağı
          TearOffCalendarCard(
            todayPrayer: todayPrayer,
            cityName: prayerState.city.name,
          ),
          const SizedBox(height: 22),

          // 3) Günün Kıssası — Kitap sayfası sadeliğinde okuma alanı
          if (kissaItem != null) ...[
            _EditorialReadingSection(
              key: const ValueKey<String>('home_featured_kissa'),
              kicker: 'Günün Kıssası',
              item: kissaItem,
              isPlaying: _playingId == kissaItem.contentId,
              isFavorite: favorites.contains(
                kissaItem.contentId,
                FavoriteItemType.kissa,
              ),
              onListen: () => _toggleListen(kissaItem),
              onFavorite: () => _toggleFavorite(kissaItem),
              onShare: () => _shareText(kissaItem),
            ),
            const SizedBox(height: 18),
          ],

          // 4) Günün Ayeti ve Hadisi — Sade tek çizgili editoryal alıntılar
          if (ayetItem != null) ...[
            _EditorialQuoteBlock(
              key: const ValueKey<String>('home_editorial_ayet'),
              label: 'Günün Ayeti',
              body: ayetItem.body,
              source: ayetItem.sourceRef,
              onListen: () => _toggleListen(ayetItem),
              isPlaying: _playingId == ayetItem.contentId,
            ),
            const SizedBox(height: 14),
          ],
          if (hadisItem != null) ...[
            _EditorialQuoteBlock(
              key: const ValueKey<String>('home_editorial_hadis'),
              label: 'Günün Hadisi',
              body: hadisItem.body,
              source: hadisItem.sourceRef,
              onListen: () => _toggleListen(hadisItem),
              isPlaying: _playingId == hadisItem.contentId,
            ),
            const SizedBox(height: 22),
          ],

          // 5) Keşfet & Araçlar — İkon kalabalığı olmadan yalın liste
          Text(
            'Keşfet',
            style: theme.textTheme.titleMedium?.copyWith(
              fontFamily: AppTheme.displayFontFamily,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                _QuietNavRow(
                  key: const ValueKey<String>('home_nav_taboo'),
                  title: 'Kıssa Tabu',
                  subtitle: '105 kartlık çevrimdışı İslami bilgi oyunu',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const TabooGameScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                _QuietNavRow(
                  key: const ValueKey<String>('home_nav_quran'),
                  title: 'Kur’an-ı Kerim Sureleri',
                  subtitle: '114 sure dizini ve Diyanet meali',
                  onTap: widget.onOpenQuranTab ?? () {},
                ),
                const Divider(height: 1),
                _QuietNavRow(
                  key: const ValueKey<String>('home_nav_duas'),
                  title: 'Dualar ve Ezanlar',
                  subtitle: 'Arapça metin, okunuş ve Türkçe meal',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const DuasAndAdhanScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                _QuietNavRow(
                  key: const ValueKey<String>('home_nav_qada'),
                  title: 'Kaza Namazları',
                  subtitle: 'Cihaz içi hesaplayıcı ve takip',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const QadaTrackerScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                _QuietNavRow(
                  key: const ValueKey<String>('home_nav_religious_days'),
                  title: 'Dini Gün ve Geceler',
                  subtitle: '2026–2027 Diyanet takvimi',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ReligiousDaysScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 6) Çok sade tek satır manevi seri notu (kalabalık kart yok)
          const SizedBox(height: 16),
          Text(
            streak.currentStreak > 0
                ? 'Manevi seriniz: ${streak.currentStreak} gün • ${streak.totalTornLeaves} takvim yaprağı çevrildi'
                : 'Her gün bir kıssa, bir ayet ve bir takvim yaprağı ile dingin bir okuma ritmi.',
            key: const ValueKey<String>('home_quiet_streak_line'),
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium,
          ),
        ],
      ),
    );
  }
}

class _EditorialReadingSection extends StatelessWidget {
  const _EditorialReadingSection({
    super.key,
    required this.kicker,
    required this.item,
    required this.isPlaying,
    required this.isFavorite,
    required this.onListen,
    required this.onFavorite,
    required this.onShare,
  });

  final String kicker;
  final DailyContentItem item;
  final bool isPlaying;
  final bool isFavorite;
  final VoidCallback onListen;
  final VoidCallback onFavorite;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final Color gold =
        isDark ? AppColors.champagneGoldLight : AppColors.champagneGoldDeep;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              kicker,
              style: theme.textTheme.labelMedium?.copyWith(
                color: gold,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              item.title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontFamily: AppTheme.displayFontFamily,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              item.body,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 10),
            Text(
              item.sourceRef,
              style: theme.textTheme.labelMedium,
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: onListen,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: Icon(
                    isPlaying
                        ? Icons.stop_circle_outlined
                        : Icons.volume_up_outlined,
                    size: 18,
                  ),
                  label: Text(isPlaying ? 'Durdur' : 'Dinle'),
                ),
                TextButton.icon(
                  onPressed: onFavorite,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor:
                        isFavorite ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                  icon: Icon(
                    isFavorite
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_outline_rounded,
                    size: 18,
                  ),
                  label: Text(isFavorite ? 'Kayıtlı' : 'Kaydet'),
                ),
                TextButton.icon(
                  onPressed: onShare,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.share_outlined, size: 17),
                  label: const Text('Paylaş'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EditorialQuoteBlock extends StatelessWidget {
  const _EditorialQuoteBlock({
    super.key,
    required this.label,
    required this.body,
    required this.source,
    required this.isPlaying,
    required this.onListen,
  });

  final String label;
  final String body;
  final String source;
  final bool isPlaying;
  final VoidCallback onListen;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: AppColors.champagneGold, width: 2.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.primary,
                  ),
                ),
              ),
              IconButton(
                tooltip: isPlaying ? 'Durdur' : 'Dinle',
                visualDensity: VisualDensity.compact,
                onPressed: onListen,
                icon: Icon(
                  isPlaying
                      ? Icons.stop_circle_outlined
                      : Icons.volume_up_outlined,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontFamily: AppTheme.displayFontFamily,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            source,
            style: theme.textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

class _QuietNavRow extends StatelessWidget {
  const _QuietNavRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(subtitle, style: theme.textTheme.labelMedium),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
