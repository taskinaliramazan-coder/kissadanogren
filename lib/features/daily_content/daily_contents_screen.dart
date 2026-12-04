import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/audio_player_service.dart';
import '../../core/sharing/share_service.dart';
import '../../core/sharing/widget_card_capture.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/islamic_pattern_painter.dart';
import '../../core/widgets/brand_logo.dart';
import '../favorites/favorites_provider.dart';
import '../streak/spiritual_streak_provider.dart';
import 'content_models.dart';
import 'daily_content_provider.dart';
import 'semantic_search_engine.dart';

/// Özel kolajlı, sağa-sola kaydırmalı (scale/parallax `PageView`) Günlük İçerikler ekranı:
/// - Her içerik türüne özel görsel kolaj çerçevesi (Ayet: mat altın tezhip, Hadis: adaçayı-krem varak,
///   Söz: minimal tipografik kolaj, Kıssa: sıcak kum/altın hikâye kartı)
/// - Tüm türlerde çevrimdışı Türkçe sesli dinleme (MP3 + yerleşik cihaz TTS)
/// - Her kartta `RepaintBoundary` ile yüksek çözünürlüklü PNG görsel paylaşımı
class DailyContentsScreen extends ConsumerStatefulWidget {
  const DailyContentsScreen({super.key});

  @override
  ConsumerState<DailyContentsScreen> createState() =>
      _DailyContentsScreenState();
}

class _DailyContentsScreenState extends ConsumerState<DailyContentsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _listController = ScrollController();
  late final PageController _pageController;
  int _currentSwipeIndex = 0;
  String? _playingContentId;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.92);
  }

  @override
  void dispose() {
    if (_playingContentId != null) {
      ref.read(contentAudioServiceProvider).stop();
    }
    _searchController.dispose();
    _listController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(dailyContentControllerProvider.notifier).clearSearch();
    if (_listController.hasClients) {
      _listController.jumpTo(0);
    }
  }

  void _applyConceptChip(SemanticConcept concept) {
    final String queryText =
        concept.aliases.isNotEmpty ? concept.aliases.first : concept.label;
    _searchController.text = queryText;
    _searchController.selection = TextSelection.fromPosition(
      TextPosition(offset: queryText.length),
    );
    ref.read(dailyContentControllerProvider.notifier).setSearchQuery(queryText);
  }

  void _selectCategoryChip(DailyContentType? type, List<DailyContentItem> all) {
    ref.read(dailyContentControllerProvider.notifier).selectTypeFilter(type);
    if (type == DailyContentType.kissa) {
      ref
          .read(spiritualStreakProvider.notifier)
          .recordActivity(SpiritualActivity.kissaRead);
    }
    if (type != null && _pageController.hasClients) {
      final int idx = all.indexWhere((DailyContentItem e) => e.type == type);
      if (idx >= 0) {
        setState(() => _currentSwipeIndex = idx);
      }
    }
  }

  Future<void> _toggleAudio(BuildContext context, DailyContentItem item) async {
    final ContentAudioService audio = ref.read(contentAudioServiceProvider);
    if (_playingContentId == item.contentId) {
      await audio.stop();
      if (mounted) {
        setState(() => _playingContentId = null);
      }
      return;
    }

    audio.setOnCompleted(() {
      if (mounted && _playingContentId == item.contentId) {
        setState(() => _playingContentId = null);
      }
    });

    setState(() => _playingContentId = item.contentId);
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
      setState(() => _playingContentId = null);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Sesli okuma bu cihazda şu an başlatılamadı'),
          ),
        );
    }
  }

  FavoriteItemType _mapFavoriteType(DailyContentType type) {
    return switch (type) {
      DailyContentType.ayet => FavoriteItemType.ayet,
      DailyContentType.hadis => FavoriteItemType.hadis,
      DailyContentType.soz => FavoriteItemType.soz,
      DailyContentType.kissa => FavoriteItemType.kissa,
    };
  }

  Future<void> _copyItem(BuildContext context, DailyContentItem item) async {
    await ref.read(contentShareServiceProvider).copyText(item.formattedShareText);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('İçerik panoya kopyalandı')));
  }

  Future<void> _shareItem(BuildContext context, DailyContentItem item) async {
    final ShareOutcome outcome =
        await ref.read(contentShareServiceProvider).shareText(
              text: item.formattedShareText,
              subject: '${item.type.label} — ${item.title}',
            );
    if (!context.mounted) return;
    if (outcome == ShareOutcome.copiedFallback) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Paylaşım menüsü bulunamadı, içerik panoya kopyalandı'),
          ),
        );
    }
  }

  Future<void> _shareItemAsPng(
    BuildContext context,
    DailyContentItem item,
    GlobalKey boundaryKey,
  ) async {
    final Uint8List? png = await WidgetCardCapture.capturePng(boundaryKey);
    if (!context.mounted) return;
    if (png != null && png.isNotEmpty) {
      final ShareOutcome outcome =
          await ref.read(contentShareServiceProvider).shareImage(
                bytes: png,
                fileName: 'kissadan_${item.contentId}.png',
                text: item.formattedShareText,
                subject: '${item.type.label} — ${item.title}',
              );
      if (!context.mounted) return;
      final String msg = switch (outcome) {
        ShareOutcome.shared => 'Görsel kart paylaşım ekranı açıldı',
        ShareOutcome.copiedFallback =>
          'Paylaşım menüsü bulunamadı, içerik panoya kopyalandı',
        ShareOutcome.failed => 'Görsel paylaşımı şu an tamamlanamadı',
      };
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(msg)));
    } else {
      await _shareItem(context, item);
    }
  }

  Future<void> _toggleFavorite(
    BuildContext context,
    DailyContentItem item,
  ) async {
    final bool saved =
        await ref.read(favoritesControllerProvider.notifier).toggleFavorite(
              itemId: item.contentId,
              itemType: _mapFavoriteType(item.type),
              title: item.title,
              body: item.body,
              sourceRef: item.sourceRef,
            );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            saved ? 'Favorilerim arşivine eklendi' : 'Favorilerden çıkarıldı',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final DailyContentState state = ref.watch(dailyContentControllerProvider);
    final FavoritesState favorites = ref.watch(favoritesControllerProvider);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    final DailyContentBundle? bundle = state.bundle;
    final List<String> dates = bundle?.cachedDateKeys ?? const <String>[];
    final String? activeDate = state.activeDateKey;
    final int currentDateIndex =
        activeDate == null ? -1 : dates.indexOf(activeDate);
    final List<DailyContentItem> allToday = state.activeDateItems;
    final List<DailyContentItem> visibleItems = state.visibleDailyItems;
    final bool isSearching = state.isSearching;
    final List<SemanticSearchResult> searchResults = state.searchResults;
    final List<SemanticConcept> featuredConcepts = state.semanticIndex.concepts
        .where((SemanticConcept c) => c.featured)
        .take(5)
        .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
          child: TextField(
            key: const ValueKey<String>('daily_search_field'),
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: (String value) => ref
                .read(dailyContentControllerProvider.notifier)
                .setSearchQuery(value),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Konu veya duygu ara (ör. sabır, tevekkül)...',
              prefixIcon: const Icon(Icons.search_rounded, size: 19),
              suffixIcon: isSearching
                  ? IconButton(
                      key: const ValueKey<String>('daily_search_clear_button'),
                      tooltip: 'Aramayı Temizle',
                      onPressed: _clearSearch,
                      icon: const Icon(Icons.close_rounded, size: 18),
                    )
                  : null,
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () =>
                ref.read(dailyContentControllerProvider.notifier).refresh(),
            child: ListView(
              key: const ValueKey<String>('daily_contents_list'),
              controller: _listController,
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
              children: [
                // Kompakt tarih gezgini
                Row(
                  children: [
                    IconButton(
                      key: const ValueKey<String>('daily_prev_day_button'),
                      tooltip: 'Önceki Gün',
                      visualDensity: VisualDensity.compact,
                      onPressed: currentDateIndex > 0
                          ? () => ref
                              .read(dailyContentControllerProvider.notifier)
                              .selectDate(dates[currentDateIndex - 1])
                          : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            activeDate != null
                                ? formatTurkishShortDate(activeDate)
                                : 'Günün Okumaları',
                            key: const ValueKey<String>(
                              'daily_active_date_text',
                            ),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleLarge,
                          ),
                          if (dates.isNotEmpty)
                            Text(
                              '${dates.length} günlük çevrimdışı arşiv',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.labelSmall,
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const ValueKey<String>('daily_next_day_button'),
                      tooltip: 'Sonraki Gün',
                      visualDensity: VisualDensity.compact,
                      onPressed: currentDateIndex >= 0 &&
                              currentDateIndex < dates.length - 1
                          ? () => ref
                              .read(dailyContentControllerProvider.notifier)
                              .selectDate(dates[currentDateIndex + 1])
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),

                // Öne çıkan kavram çipleri
                if (featuredConcepts.isNotEmpty && !isSearching) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final SemanticConcept concept in featuredConcepts)
                        ActionChip(
                          key: ValueKey<String>('semantic_chip_${concept.id}'),
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          label: Text(
                            concept.label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurface,
                            ),
                          ),
                          onPressed: () => _applyConceptChip(concept),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),

                // Kategori filtre şeridi
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      key: const ValueKey<String>('daily_filter_all'),
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      label: const Text('Tümü'),
                      selected: state.selectedTypeFilter == null,
                      onSelected: (_) => _selectCategoryChip(null, allToday),
                    ),
                    for (final DailyContentType type in DailyContentType.values)
                      ChoiceChip(
                        key: ValueKey<String>('daily_filter_${type.storageKey}'),
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        label: Text(type.shortLabel),
                        selected: state.selectedTypeFilter == type,
                        onSelected: (_) => _selectCategoryChip(type, allToday),
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                if (state.isLoading && bundle == null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Günlük okumalar hazırlanıyor...',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  )
                else if (state.errorMessage != null && bundle == null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Icon(
                            Icons.cloud_off_rounded,
                            size: 34,
                            color: scheme.primary,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            state.errorMessage!,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            onPressed: () => ref
                                .read(dailyContentControllerProvider.notifier)
                                .refresh(),
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Tekrar Dene'),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (isSearching) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      searchResults.isEmpty
                          ? '"${state.searchQuery.trim()}" için eşleşme bulunamadı.'
                          : '"${state.searchQuery.trim()}" için ${searchResults.length} akıllı eşleşme bulundu',
                      key: const ValueKey<String>('daily_search_summary'),
                      style: theme.textTheme.labelMedium,
                    ),
                  ),
                  if (searchResults.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Text(
                          'Sabır, şükür, emanet veya dua gibi bir kavram deneyebilirsiniz.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    )
                  else
                    for (int i = 0; i < searchResults.length; i++) ...[
                      _CollageDailyContentCard(
                        key: ValueKey<String>(
                          'search_card_${searchResults[i].item.contentId}',
                        ),
                        item: searchResults[i].item,
                        dateBadge: formatTurkishShortDate(
                          searchResults[i].item.contentDate,
                        ),
                        isFavorite: favorites.contains(
                          searchResults[i].item.contentId,
                          _mapFavoriteType(searchResults[i].item.type),
                        ),
                        isPlaying:
                            _playingContentId == searchResults[i].item.contentId,
                        onToggleAudio: () =>
                            _toggleAudio(context, searchResults[i].item),
                        onToggleFavorite: () =>
                            _toggleFavorite(context, searchResults[i].item),
                        onCopy: () => _copyItem(context, searchResults[i].item),
                        onShare: () =>
                            _shareItem(context, searchResults[i].item),
                        onSharePng: (GlobalKey k) => _shareItemAsPng(
                          context,
                          searchResults[i].item,
                          k,
                        ),
                      ),
                      if (i < searchResults.length - 1)
                        const SizedBox(height: 12),
                    ],
                ] else if (visibleItems.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Seçili tarih için okuma bulunamadı.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                else if (state.selectedTypeFilter == null &&
                    visibleItems.length > 1) ...[
                  // Sağa-sola kaydırmalı özel kolaj destesi (scale + parallax)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Sağa / sola kaydırarak keşfedin (${(_currentSwipeIndex % visibleItems.length) + 1}/${visibleItems.length})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List<Widget>.generate(visibleItems.length,
                            (int i) {
                          final bool active =
                              i == _currentSwipeIndex % visibleItems.length;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.only(left: 5),
                            width: active ? 20 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: active
                                  ? AppColors.champagneGold
                                  : scheme.outline.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 455,
                    child: PageView.builder(
                      key: const ValueKey<String>('daily_swipe_pager'),
                      controller: _pageController,
                      itemCount: visibleItems.length,
                      onPageChanged: (int idx) {
                        setState(() => _currentSwipeIndex = idx);
                        if (visibleItems[idx].type == DailyContentType.kissa) {
                          ref
                              .read(spiritualStreakProvider.notifier)
                              .recordActivity(SpiritualActivity.kissaRead);
                        }
                      },
                      itemBuilder: (BuildContext context, int index) {
                        final DailyContentItem item = visibleItems[index];
                        return AnimatedBuilder(
                          animation: _pageController,
                          builder: (BuildContext context, Widget? child) {
                            double pageOffset = 0.0;
                            if (_pageController.hasClients &&
                                _pageController.position.hasContentDimensions) {
                              pageOffset = (_pageController.page ??
                                      _currentSwipeIndex.toDouble()) -
                                  index;
                            }
                            final double scale =
                                (1 - (pageOffset.abs() * 0.06)).clamp(0.93, 1.0);
                            return Transform.scale(
                              scale: scale,
                              child: child,
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(right: 10),
                            child: SingleChildScrollView(
                              child: _CollageDailyContentCard(
                                key: ValueKey<String>(
                                  'daily_card_${item.type.storageKey}',
                                ),
                                item: item,
                                isFavorite: favorites.contains(
                                  item.contentId,
                                  _mapFavoriteType(item.type),
                                ),
                                isPlaying: _playingContentId == item.contentId,
                                onToggleAudio: () =>
                                    _toggleAudio(context, item),
                                onToggleFavorite: () =>
                                    _toggleFavorite(context, item),
                                onCopy: () => _copyItem(context, item),
                                onShare: () => _shareItem(context, item),
                                onSharePng: (GlobalKey k) =>
                                    _shareItemAsPng(context, item, k),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ] else ...[
                  // Tek kategori seçildiğinde tam genişlikte özel kolaj kartı
                  for (int i = 0; i < visibleItems.length; i++) ...[
                    _CollageDailyContentCard(
                      key: ValueKey<String>(
                        'daily_card_${visibleItems[i].type.storageKey}',
                      ),
                      item: visibleItems[i],
                      isFavorite: favorites.contains(
                        visibleItems[i].contentId,
                        _mapFavoriteType(visibleItems[i].type),
                      ),
                      isPlaying: _playingContentId == visibleItems[i].contentId,
                      onToggleAudio: () =>
                          _toggleAudio(context, visibleItems[i]),
                      onToggleFavorite: () =>
                          _toggleFavorite(context, visibleItems[i]),
                      onCopy: () => _copyItem(context, visibleItems[i]),
                      onShare: () => _shareItem(context, visibleItems[i]),
                      onSharePng: (GlobalKey k) =>
                          _shareItemAsPng(context, visibleItems[i], k),
                    ),
                    if (i < visibleItems.length - 1) const SizedBox(height: 12),
                  ],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Her içerik türüne özel kolaj çerçevesi + PNG paylaşım sınırı + alt imza logosu.
class _CollageDailyContentCard extends StatefulWidget {
  const _CollageDailyContentCard({
    super.key,
    required this.item,
    this.dateBadge,
    required this.isFavorite,
    required this.isPlaying,
    required this.onToggleAudio,
    required this.onToggleFavorite,
    required this.onCopy,
    required this.onShare,
    required this.onSharePng,
  });

  final DailyContentItem item;
  final String? dateBadge;
  final bool isFavorite;
  final bool isPlaying;
  final VoidCallback onToggleAudio;
  final VoidCallback onToggleFavorite;
  final VoidCallback onCopy;
  final VoidCallback onShare;
  final ValueChanged<GlobalKey> onSharePng;

  @override
  State<_CollageDailyContentCard> createState() =>
      _CollageDailyContentCardState();
}

class _CollageDailyContentCardState extends State<_CollageDailyContentCard> {
  final GlobalKey _pngKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final DailyContentItem item = widget.item;

    final ({
      Color bg,
      Color border,
      Color accent,
      Color pattern,
      bool doubleFrame,
      bool quoteMark,
    }) style = switch (item.type) {
      // Günün Ayeti: Mat şampanya altını çerçeveli geometrik tezhip kartı
      DailyContentType.ayet => (
          bg: isDark ? const Color(0xFF1B2823) : const Color(0xFFFCF9F0),
          border: AppColors.champagneGold,
          accent: isDark
              ? AppColors.champagneGoldLight
              : AppColors.champagneGoldDeep,
          pattern: AppColors.champagneGold,
          doubleFrame: true,
          quoteMark: false,
        ),
      // Günün Hadisi: Adaçayı-krem katmanlı klasik varak kartı
      DailyContentType.hadis => (
          bg: isDark ? AppColors.darkCard : AppColors.lightCream,
          border: isDark ? AppColors.mintGreen.withValues(alpha: 0.45) : AppColors.sage,
          accent: scheme.primary,
          pattern: AppColors.mintGreen,
          doubleFrame: true,
          quoteMark: false,
        ),
      // İlham Verici Söz: Minimal tipografik kolaj
      DailyContentType.soz => (
          bg: isDark ? const Color(0xFF1A2521) : AppColors.sandCream,
          border: AppColors.champagneGold.withValues(alpha: 0.55),
          accent: isDark
              ? AppColors.champagneGoldLight
              : AppColors.champagneGoldDeep,
          pattern: AppColors.deepSage,
          doubleFrame: false,
          quoteMark: true,
        ),
      // Kıssadan Öğren Hikâyesi: Sıcak kum/altın detaylı hikâye kartı
      DailyContentType.kissa => (
          bg: isDark ? const Color(0xFF1E2924) : const Color(0xFFF9F4E8),
          border: AppColors.champagneGold.withValues(alpha: 0.72),
          accent: isDark
              ? AppColors.champagneGoldLight
              : AppColors.champagneGoldDeep,
          pattern: AppColors.champagneGold,
          doubleFrame: false,
          quoteMark: false,
        ),
    };

    return Container(
      decoration: BoxDecoration(
        color: style.bg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: style.border, width: 1.25),
        boxShadow: AppShadows.softCard(theme.brightness),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // PNG paylaşımına dâhil edilen kolaj gövdesi + alt Kıssadan Öğren imzası
          RepaintBoundary(
            key: _pngKey,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(21),
              ),
              child: Container(
                color: style.bg,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: IslamicGeometricPatternPainter(
                          lineColor: style.pattern,
                          opacity: isDark ? 0.055 : 0.065,
                          cellSize: 72,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                      child: Container(
                        padding: style.doubleFrame
                            ? const EdgeInsets.all(14)
                            : const EdgeInsets.all(4),
                        decoration: style.doubleFrame
                            ? BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: style.border.withValues(alpha: 0.45),
                                  width: 0.9,
                                ),
                              )
                            : null,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Tür üst şeridi
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: style.accent.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Icon(
                                    item.type.icon,
                                    size: 16,
                                    color: style.accent,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    item.type.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: style.accent,
                                    ),
                                  ),
                                ),
                                if (widget.dateBadge != null) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    widget.dateBadge!,
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (style.quoteMark)
                              Text(
                                '“',
                                style: TextStyle(
                                  fontFamily: AppTheme.displayFontFamily,
                                  fontSize: 44,
                                  height: 0.72,
                                  color: style.accent.withValues(alpha: 0.55),
                                ),
                              ),
                            Text(
                              item.title,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontFamily: AppTheme.displayFontFamily,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              item.body,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                fontFamily: item.type == DailyContentType.soz
                                    ? AppTheme.displayFontFamily
                                    : AppTheme.bodyFontFamily,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Kaynak: ${item.sourceRef}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: style.accent,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                const BrandLogo(size: 16),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    'Kıssadan Öğren',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontFamily: AppTheme.displayFontFamily,
                                      fontWeight: FontWeight.w700,
                                      color: scheme.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Alt etkileşim çubuğu (Dinle / Durdur · Kaydet · Görsel · Kopyala · Paylaş)
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
            child: Wrap(
              spacing: 4,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  key: ValueKey<String>('daily_listen_${item.contentId}'),
                  onPressed: widget.onToggleAudio,
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                  ),
                  icon: Icon(
                    widget.isPlaying
                        ? Icons.stop_circle_outlined
                        : Icons.volume_up_outlined,
                    size: 17,
                  ),
                  label: Text(widget.isPlaying ? 'Durdur' : 'Dinle'),
                ),
                TextButton.icon(
                  key: ValueKey<String>('daily_favorite_${item.contentId}'),
                  onPressed: widget.onToggleFavorite,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: widget.isFavorite
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                  icon: Icon(
                    widget.isFavorite
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_outline_rounded,
                    size: 18,
                  ),
                  label: Text(widget.isFavorite ? 'Kayıtlı' : 'Kaydet'),
                ),
                IconButton(
                  key: ValueKey<String>('daily_share_png_${item.contentId}'),
                  tooltip: 'Görsel Olarak Paylaş',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => widget.onSharePng(_pngKey),
                  icon: const Icon(Icons.image_outlined, size: 19),
                ),
                IconButton(
                  key: ValueKey<String>('daily_copy_${item.contentId}'),
                  tooltip: 'Kopyala',
                  visualDensity: VisualDensity.compact,
                  onPressed: widget.onCopy,
                  icon: const Icon(Icons.copy_rounded, size: 19),
                ),
                IconButton(
                  key: ValueKey<String>('daily_share_${item.contentId}'),
                  tooltip: 'Paylaş',
                  visualDensity: VisualDensity.compact,
                  onPressed: widget.onShare,
                  icon: const Icon(Icons.share_outlined, size: 19),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
