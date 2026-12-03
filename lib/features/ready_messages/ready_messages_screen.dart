import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/turkey_cities.dart' show normalizeTurkishQuery;
import '../../core/sharing/share_service.dart';
import '../../core/theme/app_theme.dart';
import '../daily_content/content_models.dart';
import '../daily_content/daily_content_provider.dart';
import '../favorites/favorites_provider.dart';

/// Derli toplu, sade ve minimal Hazır Mesajlar ekranı:
/// Cuma, Kandil, Bayram ve Ramazan için özenli tebrik ve görsel kartları.
class ReadyMessagesScreen extends ConsumerStatefulWidget {
  const ReadyMessagesScreen({super.key});

  @override
  ConsumerState<ReadyMessagesScreen> createState() =>
      _ReadyMessagesScreenState();
}

class _ReadyMessagesScreenState extends ConsumerState<ReadyMessagesScreen> {
  ReadyMessageCategory? _selectedCategory;
  String _searchQuery = '';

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

  Future<void> _shareMessageImage(ReadyMessageItem item) async {
    final String? assetPath = item.imageAsset;
    if (assetPath == null || assetPath.trim().isEmpty) {
      await _shareMessage(item);
      return;
    }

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
    } catch (_) {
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

    return RefreshIndicator(
      onRefresh: () =>
          ref.read(dailyContentControllerProvider.notifier).refresh(),
      child: ListView(
        key: const ValueKey<String>('ready_messages_list'),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          TextField(
            key: const ValueKey<String>('ready_messages_search_field'),
            onChanged: (String value) => setState(() => _searchQuery = value),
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
                onSelected: (_) => setState(() => _selectedCategory = null),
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
                  onSelected: (_) =>
                      setState(() => _selectedCategory = category),
                ),
            ],
          ),
          const SizedBox(height: 14),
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
          else
            for (int i = 0; i < filtered.length; i++) ...[
              _MinimalMessageCard(
                key: ValueKey<String>('ready_message_card_${filtered[i].id}'),
                item: filtered[i],
                assetBundle: assetBundle,
                isFavorite: favorites.contains(
                  filtered[i].id,
                  FavoriteItemType.mesaj,
                ),
                onCopy: () => _copyMessage(filtered[i]),
                onShare: () => _shareMessage(filtered[i]),
                onShareImage: filtered[i].hasVisualCard
                    ? () => _shareMessageImage(filtered[i])
                    : null,
                onToggleFavorite: () => _toggleFavorite(filtered[i]),
              ),
              if (i < filtered.length - 1) const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _MinimalMessageCard extends StatelessWidget {
  const _MinimalMessageCard({
    super.key,
    required this.item,
    required this.assetBundle,
    required this.isFavorite,
    required this.onCopy,
    required this.onShare,
    this.onShareImage,
    required this.onToggleFavorite,
  });

  final ReadyMessageItem item;
  final AssetBundle assetBundle;
  final bool isFavorite;
  final VoidCallback onCopy;
  final VoidCallback onShare;
  final VoidCallback? onShareImage;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 3,
                  height: 16,
                  decoration: BoxDecoration(
                    color: AppColors.mintGreen,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.title,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  item.category.label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            if (item.imageAsset != null &&
                item.imageAsset!.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              ClipRRect(
                key: ValueKey<String>('message_image_preview_${item.id}'),
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 156,
                  width: double.infinity,
                  child: Image.asset(
                    item.imageAsset!,
                    bundle: assetBundle,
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
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 10),
            const Divider(),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton.icon(
                  key: ValueKey<String>('message_copy_${item.id}'),
                  onPressed: onCopy,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 17),
                  label: const Text('Kopyala'),
                ),
                TextButton.icon(
                  key: ValueKey<String>('message_share_${item.id}'),
                  onPressed: onShare,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.share_outlined, size: 17),
                  label: const Text('Paylaş'),
                ),
                if (onShareImage != null)
                  TextButton.icon(
                    key: ValueKey<String>('message_share_image_${item.id}'),
                    onPressed: onShareImage,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.photo_outlined, size: 17),
                    label: const Text('Görsel'),
                  ),
                IconButton(
                  key: ValueKey<String>('message_favorite_${item.id}'),
                  tooltip: isFavorite ? 'Favoriden Çıkar' : 'Favorile',
                  visualDensity: VisualDensity.compact,
                  onPressed: onToggleFavorite,
                  icon: Icon(
                    isFavorite
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_outline_rounded,
                    size: 19,
                    color: isFavorite ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
