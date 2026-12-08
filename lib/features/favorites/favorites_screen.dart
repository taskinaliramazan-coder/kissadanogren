import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/sharing/share_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../tools/goodness_garden_screen.dart';
import '../tools/zakat_calculator_screen.dart';
import 'favorites_provider.dart';

/// Çevrimdışı Favorilerim Arşivi ekranı (Drift `favorites` tablosu).
/// Ayet, Hadis, Söz, Kıssa ve Hazır Mesaj kayıtlarını kategorize eder,
/// kopyalama, paylaşma ve arşivden çıkarma işlemlerini destekler.
class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  Future<void> _copyFavorite(
    BuildContext context,
    WidgetRef ref,
    FavoriteItem item,
    AppL10n l10n,
  ) async {
    await ref.read(contentShareServiceProvider).copyText(item.formattedShareText);
    if (!context.mounted) return;
    showAppSnackBar(context, l10n.t('libCopyDoneToast'), isSuccess: true);
  }

  Future<void> _shareFavorite(
    BuildContext context,
    WidgetRef ref,
    FavoriteItem item,
    AppL10n l10n,
  ) async {
    final ShareOutcome outcome =
        await ref.read(contentShareServiceProvider).shareText(
              text: item.formattedShareText,
              subject: item.title,
            );
    if (!context.mounted) return;
    if (outcome == ShareOutcome.copiedFallback) {
      showAppSnackBar(context, l10n.t('libShareFallbackToast'));
    }
  }

  Future<void> _removeFavorite(
    BuildContext context,
    WidgetRef ref,
    FavoriteItem item,
    AppL10n l10n,
  ) async {
    await ref.read(favoritesControllerProvider.notifier).removeFavorite(
          itemId: item.itemId,
          itemType: item.itemType,
        );
    if (!context.mounted) return;
    showAppSnackBar(context, l10n.t('ilmihalRemovedToast'));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FavoritesState state = ref.watch(favoritesControllerProvider);
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppColorTokens tokens = AppColorTokens.of(context);
    final List<FavoriteItem> visible = state.filteredItems;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('libBookmarksTitle')),
      ),
      body: ListView(
        key: const ValueKey<String>('favorites_list'),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          // Defterim & Araçlar: İyilik Bahçesi + Zekât & Fitre Hesaplayıcı
          Row(
            children: [
              Expanded(
                child: Card(
                  child: InkWell(
                    key: const ValueKey<String>('defterim_garden_card'),
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const GoodnessGardenScreen(),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.local_florist_outlined,
                            size: 20,
                            color: tokens.accentStart,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.goodnessGardenTitle(
                              ref.watch(userDisplayNameProvider),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Card(
                  child: InkWell(
                    key: const ValueKey<String>('defterim_zakat_card'),
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ZakatCalculatorScreen(),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.calculate_outlined,
                            size: 20,
                            color: tokens.accentEnd,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.t('worshipZakatTitle'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  key: const ValueKey<String>('favorites_filter_all'),
                  label: Text(
                    '${l10n.t('exploreFilterAll')} (${state.items.length})',
                  ),
                  selected: state.selectedFilter == null,
                  onSelected: (_) => ref
                      .read(favoritesControllerProvider.notifier)
                      .selectFilter(null),
                ),
                for (final FavoriteItemType type in FavoriteItemType.values)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: ChoiceChip(
                      key: ValueKey<String>(
                        'favorites_filter_${type.storageKey}',
                      ),
                      label: Text(
                        '${type.label} (${state.items.where((FavoriteItem e) => e.itemType == type).length})',
                      ),
                      selected: state.selectedFilter == type,
                      onSelected: (_) => ref
                          .read(favoritesControllerProvider.notifier)
                          .selectFilter(type),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (state.isLoading && state.items.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.t('loading'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            )
          else if (visible.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: tokens.accentStart.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        Icons.bookmark_outline_rounded,
                        size: 28,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      state.items.isEmpty
                          ? l10n.t('libBookmarksEmpty')
                          : l10n.t('libBookmarksEmptyCategory'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.t('libBookmarksHint'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            )
          else ...[
            for (int i = 0; i < visible.length; i++) ...[
              _FavoriteArchiveCard(
                key: ValueKey<String>('favorite_card_${visible[i].compositeKey}'),
                item: visible[i],
                onCopy: () => _copyFavorite(context, ref, visible[i], l10n),
                onShare: () => _shareFavorite(context, ref, visible[i], l10n),
                onRemove: () => _removeFavorite(context, ref, visible[i], l10n),
              ),
              if (i < visible.length - 1) const SizedBox(height: 14),
            ],
          ],
        ],
      ),
    );
  }
}

class _FavoriteArchiveCard extends StatelessWidget {
  const _FavoriteArchiveCard({
    super.key,
    required this.item,
    required this.onCopy,
    required this.onShare,
    required this.onRemove,
  });

  final FavoriteItem item;
  final VoidCallback onCopy;
  final VoidCallback onShare;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(item.itemType.icon, size: 17, color: scheme.primary),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      item.itemType.label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(item.title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(item.body, style: theme.textTheme.bodyLarge),
            if (item.sourceRef != null && item.sourceRef!.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                item.itemType == FavoriteItemType.mesaj
                    ? 'Kategori: ${item.sourceRef}'
                    : 'Kaynak: ${item.sourceRef}',
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  key: ValueKey<String>('favorite_copy_${item.compositeKey}'),
                  onPressed: onCopy,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(44, 42),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Kopyala'),
                ),
                OutlinedButton.icon(
                  key: ValueKey<String>('favorite_share_${item.compositeKey}'),
                  onPressed: onShare,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(44, 42),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  icon: const Icon(Icons.share_outlined, size: 18),
                  label: const Text('Paylaş'),
                ),
                OutlinedButton.icon(
                  key: ValueKey<String>('favorite_remove_${item.compositeKey}'),
                  onPressed: onRemove,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(44, 42),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    foregroundColor: scheme.error,
                    side: BorderSide(color: scheme.error.withValues(alpha: 0.6)),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Kaldır'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
