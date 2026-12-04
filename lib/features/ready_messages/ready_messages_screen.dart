import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/turkey_cities.dart' show normalizeTurkishQuery;
import '../../core/sharing/share_service.dart';
import '../../core/sharing/widget_card_capture.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/islamic_pattern_painter.dart';
import '../../core/widgets/brand_logo.dart';
import '../daily_content/content_models.dart';
import '../daily_content/daily_content_provider.dart';
import '../favorites/favorites_provider.dart';

/// Özel kolajlı, sağa-sola kaydırmalı (`PageView` + ölçek/parallax) Hazır Mesajlar ekranı:
/// Cuma, Kandil, Bayram ve Ramazan için özenli tebrik kolajları ve PNG/JPEG görsel paylaşımı.
class ReadyMessagesScreen extends ConsumerStatefulWidget {
  const ReadyMessagesScreen({super.key});

  @override
  ConsumerState<ReadyMessagesScreen> createState() =>
      _ReadyMessagesScreenState();
}

class _ReadyMessagesScreenState extends ConsumerState<ReadyMessagesScreen> {
  ReadyMessageCategory? _selectedCategory;
  String _searchQuery = '';
  late final PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.92);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<ReadyMessageItem> _filterMessages(List<ReadyMessageItem> all) {
    final String normalizedQuery = normalizeTurkishQuery(_searchQuery);
    return all.where((ReadyMessageItem msg) {
      if (_selectedCategory != null && msg.category != _selectedCategory) {
        return false;
      }
      if (normalizedQuery.isEmpty) return true;
      return normalizeTurkishQuery(msg.title).contains(normalizedQuery) ||
          normalizeTurkishQuery(msg.body).contains(normalizedQuery) ||
          normalizeTurkishQuery(msg.category.label).contains(normalizedQuery);
    }).toList();
  }

  void _resetDeckToStart() {
    _currentPage = 0;
    if (_pageController.hasClients) {
      _pageController.jumpToPage(0);
    }
  }

  Future<void> _copyMessage(ReadyMessageItem item) async {
    await ref.read(contentShareServiceProvider).copyText(item.formattedShareText);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Mesaj panoya kopyalandı')));
  }

  Future<void> _shareMessage(ReadyMessageItem item) async {
    final ShareOutcome outcome =
        await ref.read(contentShareServiceProvider).shareText(
              text: item.formattedShareText,
              subject: '${item.category.label} Mesajı — ${item.title}',
            );
    if (!mounted) return;
    final String feedback = switch (outcome) {
      ShareOutcome.shared => 'Paylaşım ekranı açıldı',
      ShareOutcome.copiedFallback =>
        'Paylaşım uygulaması bulunamadı, mesaj panoya kopyalandı',
      ShareOutcome.failed => 'Paylaşım şu an tamamlanamadı',
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(feedback)));
  }

  Future<void> _shareMessageImage(
    ReadyMessageItem item,
    GlobalKey pngKey,
  ) async {
    final String? assetPath = item.imageAsset;
    if (assetPath != null && assetPath.trim().isNotEmpty) {
      try {
        final AssetBundle bundle = ref.read(contentAssetBundleProvider);
        final ByteData data = await bundle.load(assetPath);
        final Uint8List bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        final String fileName = assetPath.split('/').last;
        final ShareOutcome outcome =
            await ref.read(contentShareServiceProvider).shareImage(
                  bytes: bytes,
                  fileName: fileName,
                  text: item.formattedShareText,
                  subject: '${item.category.label} Kartı — ${item.title}',
                );
        if (!mounted) return;
        final String feedback = switch (outcome) {
          ShareOutcome.shared => 'Görsel paylaşım ekranı açıldı',
          ShareOutcome.copiedFallback =>
            'Görsel paylaşılamadı, mesaj panoya kopyalandı',
          ShareOutcome.failed => 'Görsel paylaşımı şu an tamamlanamadı',
        };
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(feedback)));
        return;
      } catch (_) {
        // Asset okunamazsa RepaintBoundary PNG yakalamaya geç
      }
    }

    final Uint8List? pngBytes = await WidgetCardCapture.capturePng(pngKey);
    if (!mounted) return;
    if (pngBytes != null && pngBytes.isNotEmpty) {
      await ref.read(contentShareServiceProvider).shareImage(
            bytes: pngBytes,
            fileName: 'kissadan_${item.id}.png',
            text: item.formattedShareText,
            subject: '${item.category.label} Kartı — ${item.title}',
          );
    } else {
      await _shareMessage(item);
    }
  }

  Future<void> _toggleFavorite(ReadyMessageItem item) async {
    final bool saved =
        await ref.read(favoritesControllerProvider.notifier).toggleFavorite(
              itemId: item.id,
              itemType: FavoriteItemType.mesaj,
              title: item.title,
              body: item.body,
              sourceRef: item.category.label,
            );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            saved ? 'Mesaj favorilere eklendi' : 'Mesaj favorilerden çıkarıldı',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final DailyContentState contentState =
        ref.watch(dailyContentControllerProvider);
    final FavoritesState favorites = ref.watch(favoritesControllerProvider);
    final AssetBundle assetBundle = ref.watch(contentAssetBundleProvider);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    final List<ReadyMessageItem> allMessages =
        contentState.bundle?.readyMessages ?? const <ReadyMessageItem>[];
    final List<ReadyMessageItem> filtered = _filterMessages(allMessages);
    final int safeIndex =
        filtered.isEmpty ? 0 : _currentPage.clamp(0, filtered.length - 1);

    return RefreshIndicator(
      onRefresh: () =>
          ref.read(dailyContentControllerProvider.notifier).refresh(),
      child: ListView(
        key: const ValueKey<String>('ready_messages_list'),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
        children: [
          TextField(
            key: const ValueKey<String>('ready_messages_search_field'),
            onChanged: (String value) {
              setState(() => _searchQuery = value);
              _resetDeckToStart();
            },
            decoration: const InputDecoration(
              isDense: true,
              hintText: 'Mesajlarda ara (Cuma, kandil, bayram)...',
              prefixIcon: Icon(Icons.search_rounded, size: 19),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ChoiceChip(
                key: const ValueKey<String>('message_filter_all'),
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                label: const Text('Tümü'),
                selected: _selectedCategory == null,
                onSelected: (_) {
                  setState(() => _selectedCategory = null);
                  _resetDeckToStart();
                },
              ),
              for (final ReadyMessageCategory category
                  in ReadyMessageCategory.values)
                ChoiceChip(
                  key: ValueKey<String>(
                    'message_filter_${category.storageKey}',
                  ),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  label: Text(category.label),
                  selected: _selectedCategory == category,
                  onSelected: (_) {
                    setState(() => _selectedCategory = category);
                    _resetDeckToStart();
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (contentState.isLoading && allMessages.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Hazır mesajlar yükleniyor...',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            )
          else if (filtered.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Aramanıza uygun hazır mesaj bulunamadı.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Tebrik kartlarını sağa / sola kaydırın (${safeIndex + 1}/${filtered.length})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium,
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List<Widget>.generate(
                    filtered.length.clamp(0, 7),
                    (int i) {
                      final bool active = i == safeIndex % 7;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(left: 4),
                        width: active ? 18 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.champagneGold
                              : scheme.outline.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 415,
              child: PageView.builder(
                key: const ValueKey<String>('ready_messages_swipe_pager'),
                controller: _pageController,
                itemCount: filtered.length,
                onPageChanged: (int idx) => setState(() => _currentPage = idx),
                itemBuilder: (BuildContext context, int index) {
                  final ReadyMessageItem item = filtered[index];
                  return AnimatedBuilder(
                    animation: _pageController,
                    builder: (BuildContext context, Widget? child) {
                      double offset = 0;
                      if (_pageController.hasClients &&
                          _pageController.position.hasContentDimensions) {
                        offset = (_pageController.page ?? safeIndex.toDouble()) -
                            index;
                      }
                      final double scale =
                          (1 - (offset.abs() * 0.06)).clamp(0.93, 1.0);
                      return Transform.scale(scale: scale, child: child);
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: SingleChildScrollView(
                        child: _CollageMessageCard(
                          key: ValueKey<String>(
                            'ready_message_card_${item.id}',
                          ),
                          item: item,
                          assetBundle: assetBundle,
                          isFavorite: favorites.contains(
                            item.id,
                            FavoriteItemType.mesaj,
                          ),
                          onCopy: () => _copyMessage(item),
                          onShare: () => _shareMessage(item),
                          onShareImage: (GlobalKey pngKey) =>
                              _shareMessageImage(item, pngKey),
                          onToggleFavorite: () => _toggleFavorite(item),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CollageMessageCard extends StatefulWidget {
  const _CollageMessageCard({
    super.key,
    required this.item,
    required this.assetBundle,
    required this.isFavorite,
    required this.onCopy,
    required this.onShare,
    required this.onShareImage,
    required this.onToggleFavorite,
  });

  final ReadyMessageItem item;
  final AssetBundle assetBundle;
  final bool isFavorite;
  final VoidCallback onCopy;
  final VoidCallback onShare;
  final ValueChanged<GlobalKey> onShareImage;
  final VoidCallback onToggleFavorite;

  @override
  State<_CollageMessageCard> createState() => _CollageMessageCardState();
}

class _CollageMessageCardState extends State<_CollageMessageCard> {
  final GlobalKey _pngKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final ReadyMessageItem item = widget.item;

    final Color accent = switch (item.category) {
      ReadyMessageCategory.cuma => scheme.primary,
      ReadyMessageCategory.kandil => isDark
          ? AppColors.champagneGoldLight
          : AppColors.champagneGoldDeep,
      ReadyMessageCategory.bayram => AppColors.champagneGold,
      ReadyMessageCategory.ramazan => isDark
          ? AppColors.mintGreen
          : AppColors.deepSage,
    };

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCream,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.champagneGold.withValues(alpha: isDark ? 0.35 : 0.55),
          width: 1.2,
        ),
        boxShadow: AppShadows.softCard(theme.brightness),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RepaintBoundary(
            key: _pngKey,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(21),
              ),
              child: Container(
                color: isDark ? AppColors.darkCard : AppColors.lightCream,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: IslamicGeometricPatternPainter(
                          lineColor: accent,
                          opacity: 0.055,
                          cellSize: 68,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(item.category.icon, size: 17, color: accent),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontFamily: AppTheme.displayFontFamily,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  item.category.label,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: accent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (item.imageAsset != null &&
                              item.imageAsset!.trim().isNotEmpty) ...[
                            const SizedBox(height: 10),
                            ClipRRect(
                              key: ValueKey<String>(
                                'message_image_preview_${item.id}',
                              ),
                              borderRadius: BorderRadius.circular(14),
                              child: SizedBox(
                                height: 126,
                                width: double.infinity,
                                child: Image.asset(
                                  item.imageAsset!,
                                  bundle: widget.assetBundle,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    color: scheme.surfaceContainerHigh,
                                    alignment: Alignment.center,
                                    child: Icon(
                                      Icons.image_outlined,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Text(
                            item.body,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontFamily: AppTheme.displayFontFamily,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              const BrandLogo(size: 15),
                              const SizedBox(width: 5),
                              Text(
                                'Kıssadan Öğren',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontFamily: AppTheme.displayFontFamily,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
            child: Wrap(
              spacing: 4,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton.icon(
                  key: ValueKey<String>('message_copy_${item.id}'),
                  onPressed: widget.onCopy,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 17),
                  label: const Text('Kopyala'),
                ),
                TextButton.icon(
                  key: ValueKey<String>('message_share_${item.id}'),
                  onPressed: widget.onShare,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.share_outlined, size: 17),
                  label: const Text('Paylaş'),
                ),
                TextButton.icon(
                  key: ValueKey<String>('message_share_image_${item.id}'),
                  onPressed: () => widget.onShareImage(_pngKey),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.photo_outlined, size: 17),
                  label: const Text('Görsel'),
                ),
                IconButton(
                  key: ValueKey<String>('message_favorite_${item.id}'),
                  tooltip:
                      widget.isFavorite ? 'Favoriden Çıkar' : 'Favorile',
                  visualDensity: VisualDensity.compact,
                  onPressed: widget.onToggleFavorite,
                  icon: Icon(
                    widget.isFavorite
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_outline_rounded,
                    size: 19,
                    color: widget.isFavorite
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
