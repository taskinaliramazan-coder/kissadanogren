import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/narration_audio_service.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/notifications/notification_deep_link.dart';
import '../../core/notifications/notification_models.dart';
import '../../core/notifications/notification_provider.dart';
import '../../core/services/content_repository.dart';
import '../../core/services/remote_sync_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_svg_icons.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../core/widgets/pattern_painters.dart';
import '../../core/widgets/persistent_mini_player.dart';
import '../../core/widgets/share_card_studio.dart';
import '../favorites/favorites_provider.dart';
import '../favorites/favorites_screen.dart';
import '../kissa/kissa_library_screen.dart';
import 'klasik_kitaplar_screen.dart';

@immutable
class _LibraryModuleSpec {
  const _LibraryModuleSpec({
    required this.keyName,
    required this.titleKey,
    required this.subtitleKey,
    required this.icon,
    this.moduleKey,
  });

  final String keyName;
  final String titleKey;
  final String subtitleKey;
  final AppSvgIconName icon;
  final ContentModuleKey? moduleKey; // null => Kıssalar Arşivi
}

const List<_LibraryModuleSpec> _kLibraryModules = <_LibraryModuleSpec>[
  _LibraryModuleSpec(
    keyName: 'library_module_kissalar',
    titleKey: 'libModKissalarTitle',
    subtitleKey: 'libModKissalarSub',
    icon: AppSvgIconName.kissa,
  ),
  _LibraryModuleSpec(
    keyName: 'library_module_siyer',
    titleKey: 'libModSiyerTitle',
    subtitleKey: 'libModSiyerSub',
    icon: AppSvgIconName.libSiyer,
    moduleKey: ContentModuleKey.librarySiyer,
  ),
  _LibraryModuleSpec(
    keyName: 'library_module_hadis',
    titleKey: 'libModHadisTitle',
    subtitleKey: 'libModHadisSub',
    icon: AppSvgIconName.libHadis,
    moduleKey: ContentModuleKey.libraryHadis40,
  ),
  _LibraryModuleSpec(
    keyName: 'library_module_sahabe',
    titleKey: 'libModSahabeTitle',
    subtitleKey: 'libModSahabeSub',
    icon: AppSvgIconName.libSahabe,
    moduleKey: ContentModuleKey.librarySahabeAlimler,
  ),
  _LibraryModuleSpec(
    keyName: 'library_module_kavramlar',
    titleKey: 'libModKavramTitle',
    subtitleKey: 'libModKavramSub',
    icon: AppSvgIconName.libKavram,
    moduleKey: ContentModuleKey.libraryKavramlar,
  ),
  _LibraryModuleSpec(
    keyName: 'library_module_ilmihal',
    titleKey: 'libModIlmihalTitle',
    subtitleKey: 'libModIlmihalSub',
    icon: AppSvgIconName.libIlmihal,
    moduleKey: ContentModuleKey.libraryIlmihalFikih,
  ),
];

/// Faz 3 — Geniş & %100 Kaynaklı **İlim Kütüphanesi** (Çevrimdışı-Öncelikli + GitHub Pages).
/// - Üstte **Yeni Yayınlar** kartı (`Kıssadan Öğren · Yeni Video & Reels` + kalıcı bildirim hapı)
/// - Güven rozetleri (`✓ %100 Kaynaklı Arşiv` · `4 Dil · Güncel`)
/// - 2×3 çerçevesiz Bento ızgarası (Kıssalar, Siyer-i Nebî, 40 Hadis & Şerh, Sahabe & Âlimler,
///   İslam Kavramları, İlmihal & Fıkıh).
class IlimKutuphanesiScreen extends ConsumerStatefulWidget {
  const IlimKutuphanesiScreen({
    super.key,
    this.highlightNewReleases = false,
  });

  final bool highlightNewReleases;

  @override
  ConsumerState<IlimKutuphanesiScreen> createState() =>
      _IlimKutuphanesiScreenState();
}

@immutable
class _UnifiedSearchHit {
  const _UnifiedSearchHit({
    required this.id,
    required this.moduleTitle,
    required this.title,
    required this.snippet,
    required this.icon,
    required this.onOpen,
  });

  final String id;
  final String moduleTitle;
  final String title;
  final String snippet;
  final AppSvgIconName icon;
  final VoidCallback onOpen;
}

class _IlimKutuphanesiScreenState extends ConsumerState<IlimKutuphanesiScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _isSyncing = false;
  String _searchQuery = '';
  int _kissaCount = 0;
  List<Map<String, dynamic>> _rawKissalar = const <Map<String, dynamic>>[];
  final Map<ContentModuleKey, List<LibraryArticle>> _articlesByModule =
      <ContentModuleKey, List<LibraryArticle>>{};
  final Map<ContentModuleKey, int> _itemCounts = <ContentModuleKey, int>{};
  List<ClassicalBook> _classicalBooks = const <ClassicalBook>[];
  List<SocialFeedItem> _socialItems = const <SocialFeedItem>[];

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_loadInitial);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    final ContentRepository repo = ref.read(contentRepositoryProvider);
    final String lang = ref.read(appLanguageProvider).code;
    final List<SocialFeedItem> feed = await repo.loadSocialFeed();
    List<Map<String, dynamic>> kissaList = const <Map<String, dynamic>>[];
    try {
      final Map<String, dynamic> kData = await ref
          .read(remoteSyncServiceProvider)
          .loadModuleJson(RemoteModuleKey.kissalar);
      kissaList = (kData['stories'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .toList();
    } catch (_) {}
    final Map<ContentModuleKey, int> counts = <ContentModuleKey, int>{};
    final Map<ContentModuleKey, List<LibraryArticle>> articles =
        <ContentModuleKey, List<LibraryArticle>>{};
    for (final _LibraryModuleSpec spec in _kLibraryModules) {
      final ContentModuleKey? mk = spec.moduleKey;
      if (mk == null) continue;
      final List<LibraryArticle> items =
          await repo.loadLibraryArticles(mk, langCode: lang);
      counts[mk] = items.length;
      articles[mk] = items;
    }
    final List<ClassicalBook> books =
        await repo.loadClassicalBooks(langCode: lang);
    if (!mounted) return;
    setState(() {
      _socialItems = feed;
      _rawKissalar = kissaList;
      _kissaCount = kissaList.length;
      _classicalBooks = books;
      _articlesByModule
        ..clear()
        ..addAll(articles);
      _itemCounts
        ..clear()
        ..addAll(counts);
    });
  }

  List<_UnifiedSearchHit> _buildUnifiedHits(AppL10n l10n) {
    final String q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return const <_UnifiedSearchHit>[];
    final List<_UnifiedSearchHit> hits = <_UnifiedSearchHit>[];

    // 1) Kıssalar Arşivi
    for (final Map<String, dynamic> k in _rawKissalar) {
      final String title = (k['title'] ?? '').toString();
      final String summary = (k['summary'] ?? '').toString();
      final String cat = (k['category'] ?? '').toString();
      final String src = (k['source'] ?? '').toString();
      if (title.toLowerCase().contains(q) ||
          summary.toLowerCase().contains(q) ||
          cat.toLowerCase().contains(q) ||
          src.toLowerCase().contains(q)) {
        hits.add(
          _UnifiedSearchHit(
            id: 'kissa_${k['id'] ?? title}',
            moduleTitle: l10n.t('libModKissalarTitle'),
            title: title,
            snippet: summary.isNotEmpty ? summary : src,
            icon: AppSvgIconName.kissa,
            onOpen: () => _openModule(_kLibraryModules.first, l10n),
          ),
        );
      }
    }

    // 2) 5 İlim Kütüphanesi makale modülü
    for (final _LibraryModuleSpec spec in _kLibraryModules) {
      final ContentModuleKey? mk = spec.moduleKey;
      if (mk == null) continue;
      final List<LibraryArticle> list =
          _articlesByModule[mk] ?? const <LibraryArticle>[];
      for (final LibraryArticle a in list) {
        if (a.title.toLowerCase().contains(q) ||
            a.summary.toLowerCase().contains(q) ||
            a.body.toLowerCase().contains(q) ||
            a.commentary.toLowerCase().contains(q) ||
            a.era.toLowerCase().contains(q) ||
            a.category.toLowerCase().contains(q) ||
            a.source.toLowerCase().contains(q)) {
          hits.add(
            _UnifiedSearchHit(
              id: '${mk.key}_${a.id}',
              moduleTitle: l10n.t(spec.titleKey),
              title: a.title,
              snippet: a.summary.isNotEmpty ? a.summary : a.body,
              icon: spec.icon,
              onOpen: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => _LibraryModuleReaderScreen(
                      title: l10n.t(spec.titleKey),
                      subtitle: l10n.t(spec.subtitleKey),
                      icon: spec.icon,
                      moduleKey: mk,
                      initialArticleId: a.id,
                    ),
                  ),
                );
              },
            ),
          );
        }
      }
    }

    // 3) 7. Modül — Telifsiz Klasik Kitaplar & bölümleri
    for (final ClassicalBook b in _classicalBooks) {
      final bool bookMatches = b.title.toLowerCase().contains(q) ||
          b.author.toLowerCase().contains(q) ||
          b.summary.toLowerCase().contains(q) ||
          b.category.toLowerCase().contains(q);
      if (bookMatches) {
        hits.add(
          _UnifiedSearchHit(
            id: 'book_${b.id}',
            moduleTitle: l10n.t('libModKlasikTitle'),
            title: b.title,
            snippet: '${b.author} · ${b.summary}',
            icon: AppSvgIconName.libBooks,
            onOpen: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => KlasikKitapReaderScreen(book: b),
                ),
              );
            },
          ),
        );
      }
      for (int i = 0; i < b.chapters.length; i++) {
        final ClassicalChapter ch = b.chapters[i];
        if (ch.title.toLowerCase().contains(q) ||
            ch.body.toLowerCase().contains(q)) {
          hits.add(
            _UnifiedSearchHit(
              id: 'book_${b.id}_${ch.id}',
              moduleTitle: b.title,
              title: '${ch.number}. ${ch.title}',
              snippet: ch.body,
              icon: AppSvgIconName.libBooks,
              onOpen: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => KlasikKitapReaderScreen(
                      book: b,
                      initialChapterIndex: i,
                    ),
                  ),
                );
              },
            ),
          );
        }
      }
    }

    return hits.take(30).toList();
  }

  Future<void> _toggleNotif(bool currentEnabled, AppL10n l10n) async {
    final bool next = !currentEnabled;
    HapticFeedback.selectionClick();
    await ref.read(contentRepositoryProvider).setNewReleasesNotifEnabled(next);
    await ref
        .read(notificationCenterProvider.notifier)
        .setNewReleasesEnabled(next);
    if (!mounted) return;
    showAppSnackBar(
      context,
      next ? l10n.t('libNotifEnabledToast') : l10n.t('libNotifDisabledToast'),
      isSuccess: next,
    );
  }

  Future<void> _syncNow(AppL10n l10n) async {
    if (_isSyncing) return;
    HapticFeedback.lightImpact();
    setState(() => _isSyncing = true);
    final ContentRepository repo = ref.read(contentRepositoryProvider);
    final int updated = await repo.syncFromGitHubPages();
    final bool socialOk = await repo.syncSocialFeed();
    await _loadInitial();
    if (!mounted) return;
    setState(() => _isSyncing = false);
    final int total = updated + (socialOk ? 1 : 0);
    showAppSnackBar(
      context,
      total > 0
          ? '${l10n.t('libSyncUpdatedPrefix')} ($total)'
          : l10n.t('libSyncUpToDate'),
      isSuccess: true,
    );
  }

  void _openModule(_LibraryModuleSpec spec, AppL10n l10n) {
    final ContentModuleKey? mk = spec.moduleKey;
    if (mk == null) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            appBar: AppBar(title: Text(l10n.t(spec.titleKey))),
            body: const SafeArea(child: KissaLibraryScreen()),
            bottomNavigationBar: const PersistentMiniPlayer(),
          ),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _LibraryModuleReaderScreen(
          title: l10n.t(spec.titleKey),
          subtitle: l10n.t(spec.subtitleKey),
          icon: spec.icon,
          moduleKey: mk,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final NotificationCenterState notifState =
        ref.watch(notificationCenterProvider);
    final bool notifEnabled = notifState.preferences.masterEnabled &&
        notifState.preferences.subscribedTopics
            .contains(SparkFcmTopic.newReleases);
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final AppColorTokens tokens = AppColorTokens.of(context);
    final double scale = MediaQuery.textScalerOf(context).scale(1.0);
    final double tileHeight = (146 + (scale - 1.0).clamp(0.0, 0.6) * 58);
    final List<_UnifiedSearchHit> searchHits = _buildUnifiedHits(l10n);

    return Scaffold(
      key: const ValueKey<String>('ilim_kutuphanesi_screen'),
      backgroundColor: tokens.bg,
      body: AmbientGeometricBackdrop(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppTheme.pageHorizontalPadding,
              10,
              AppTheme.pageHorizontalPadding,
              28,
            ),
            children: [
              // 1) Üst başlık: Geri · İlim Kütüphanesi · Kaydedilenler · Canlı senkron
              Row(
                children: [
                  _CircleHeaderBtn(
                    key: const ValueKey<String>('library_back_btn'),
                    icon: Icons.arrow_back_rounded,
                    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.t('libraryScreenTitle'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _CircleHeaderBtn(
                    key: const ValueKey<String>('library_bookmarks_btn'),
                    icon: Icons.bookmark_outline_rounded,
                    tooltip: l10n.t('libBookmarksTitle'),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const FavoritesScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 6),
                  _CircleHeaderBtn(
                    key: const ValueKey<String>('library_sync_btn'),
                    icon: _isSyncing
                        ? Icons.hourglass_top_rounded
                        : Icons.sync_rounded,
                    tooltip: l10n.t('libSyncTooltip'),
                    onTap: () => _syncNow(l10n),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 1b) Tüm Kütüphanede Birleşik Arama Çubuğu (7 modül + 6 klasik kitap)
              Container(
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: AppShadows.softCard(brightness),
                ),
                child: TextField(
                  key: const ValueKey<String>('library_unified_search_field'),
                  controller: _searchCtrl,
                  onChanged: (String v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: l10n.t('libUnifiedSearchHint'),
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchQuery.isEmpty
                        ? null
                        : IconButton(
                            key: const ValueKey<String>(
                              'library_unified_search_clear',
                            ),
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _searchQuery = '');
                            },
                          ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              if (_searchQuery.trim().isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Text(
                        l10n.t('libSearchResultsTitle'),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.accentStart.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '${searchHits.length}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: tokens.accentStart,
                            fontWeight: FontWeight.w800,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (searchHits.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: tokens.surface,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: AppShadows.softCard(brightness),
                    ),
                    child: Text(
                      l10n.t('libNoResults'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  )
                else
                  for (final _UnifiedSearchHit hit in searchHits)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppTactileScale(
                        key: ValueKey<String>('library_search_hit_${hit.id}'),
                        borderRadius: 18,
                        onTap: hit.onOpen,
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: tokens.surface,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: AppShadows.softCard(brightness),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: tokens.surfaceElevated,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                alignment: Alignment.center,
                                child: AppSvgIcon(hit.icon, size: 22),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      hit.moduleTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                        color: tokens.accentStart,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      hit.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    if (hit.snippet.isNotEmpty) ...[
                                      const SizedBox(height: 3),
                                      Text(
                                        hit.snippet,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          color: tokens.textSecondary,
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 20,
                                color: tokens.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                const SizedBox(height: 6),
              ] else ...[

              // 2) Yeni Yayınlar Kartı (Kıssadan Öğren · Yeni Video & Reels + Bildirim Hapı)
              Container(
                key: const ValueKey<String>('library_new_releases_card'),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                    colors: AppColors.primaryGradient,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: AppShadows.elevatedCard(brightness),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: CornerGirihPainter(
                              color: Colors.white,
                              opacity: 0.10,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.play_circle_outline_rounded,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Text(
                                          l10n.t('libNewReleasesBadge'),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: AppColors.cardSurface,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                AppTactileScale(
                                  key: const ValueKey<String>(
                                    'library_releases_notif_pill',
                                  ),
                                  borderRadius: 99,
                                  onTap: () => _toggleNotif(notifEnabled, l10n),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 11,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: notifEnabled
                                          ? Colors.white.withValues(alpha: 0.92)
                                          : Colors.black.withValues(alpha: 0.22),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          notifEnabled
                                              ? Icons.notifications_active_rounded
                                              : Icons.notifications_off_outlined,
                                          size: 14,
                                          color: notifEnabled
                                              ? AppColors.aegeanPetrol
                                              : AppColors.cardSurface,
                                        ),
                                        const SizedBox(width: 5),
                                        Flexible(
                                          child: Text(
                                            notifEnabled
                                                ? l10n.t('libNotifOn')
                                                : l10n.t('libNotifOff'),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                              color: notifEnabled
                                                  ? AppColors.inkText
                                                  : AppColors.cardSurface,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              l10n.t('libNewReleasesTitle'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: AppColors.cardSurface,
                                fontWeight: FontWeight.w800,
                                height: 1.24,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              l10n.t('libNewReleasesSub'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.88),
                                height: 1.38,
                              ),
                            ),
                            if (_socialItems.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              for (final SocialFeedItem item
                                  in _socialItems.take(2))
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: AppTactileScale(
                                    key: ValueKey<String>(
                                      'library_social_item_${item.id}',
                                    ),
                                    borderRadius: 12,
                                    onTap: () async {
                                      await NotificationDeepLink(
                                        kind: NotificationDeepLinkKind
                                            .externalSocial,
                                        url: item.url,
                                        platform: item.platform,
                                        title: item.title,
                                      ).launchExternalIfSafe();
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black
                                            .withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            item.isInstagram
                                                ? Icons.photo_camera_outlined
                                                : Icons.smart_display_outlined,
                                            size: 16,
                                            color: AppColors.cardSurface,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              item.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.labelMedium
                                                  ?.copyWith(
                                                color: AppColors.cardSurface,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          const Icon(
                                            Icons.open_in_new_rounded,
                                            size: 14,
                                            color: Colors.white70,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 3) Güven Rozetleri (`✓ %100 Kaynaklı Arşiv` · `4 Dil · Güncel`)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _TrustChip(
                    key: const ValueKey<String>('library_trust_sourced'),
                    icon: Icons.verified_rounded,
                    label: l10n.t('libTrustSourced'),
                  ),
                  _TrustChip(
                    key: const ValueKey<String>('library_trust_langs'),
                    icon: Icons.public_rounded,
                    label: l10n.t('libTrustLanguages'),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 4) 2×3 Çerçevesiz Bento Izgarası
              for (int row = 0; row < 3; row++) ...[
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: tileHeight,
                        child: _LibraryBentoCard(
                          key: ValueKey<String>(
                            _kLibraryModules[row * 2].keyName,
                          ),
                          spec: _kLibraryModules[row * 2],
                          title: l10n.t(_kLibraryModules[row * 2].titleKey),
                          subtitle:
                              l10n.t(_kLibraryModules[row * 2].subtitleKey),
                          count: _kLibraryModules[row * 2].moduleKey == null
                              ? (_kissaCount > 0 ? _kissaCount : null)
                              : _itemCounts[
                                  _kLibraryModules[row * 2].moduleKey!],
                          countSuffix: l10n.t('libEntrySuffix'),
                          onTap: () =>
                              _openModule(_kLibraryModules[row * 2], l10n),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppTheme.cardGap),
                    Expanded(
                      child: SizedBox(
                        height: tileHeight,
                        child: _LibraryBentoCard(
                          key: ValueKey<String>(
                            _kLibraryModules[row * 2 + 1].keyName,
                          ),
                          spec: _kLibraryModules[row * 2 + 1],
                          title: l10n.t(_kLibraryModules[row * 2 + 1].titleKey),
                          subtitle:
                              l10n.t(_kLibraryModules[row * 2 + 1].subtitleKey),
                          count: _kLibraryModules[row * 2 + 1].moduleKey == null
                              ? (_kissaCount > 0 ? _kissaCount : null)
                              : _itemCounts[
                                  _kLibraryModules[row * 2 + 1].moduleKey!],
                          countSuffix: l10n.t('libEntrySuffix'),
                          onTap: () =>
                              _openModule(_kLibraryModules[row * 2 + 1], l10n),
                        ),
                      ),
                    ),
                  ],
                ),
                if (row < 2) const SizedBox(height: AppTheme.cardGap),
              ],
              const SizedBox(height: AppTheme.cardGap),

              // 5) 7. Modül — Telifsiz Klasik Kitaplar (tam genişlik vurgulu kart)
              AppTactileScale(
                key: const ValueKey<String>('library_module_klasik_kitaplar'),
                borderRadius: 22,
                pressedScale: 0.985,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const KlasikKitaplarScreen(),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: AppShadows.softCard(brightness),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: tokens.surfaceElevated,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: const AppSvgIcon(
                          AppSvgIconName.libBooks,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.t('libModKlasikTitle'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              l10n.t('libModKlasikSub'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: tokens.textSecondary,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      if (_classicalBooks.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.accentStart.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '${_classicalBooks.length} ${l10n.t('libBookSuffix')}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: tokens.accentStart,
                              fontWeight: FontWeight.w700,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: tokens.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleHeaderBtn extends StatelessWidget {
  const _CircleHeaderBtn({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Brightness brightness = Theme.of(context).brightness;
    final bool isDark = brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: AppTactileScale(
        borderRadius: 99,
        pressedScale: 0.92,
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDark
                ? AppColors.darkSoftSurface.withValues(alpha: 0.90)
                : AppColors.cardSurface.withValues(alpha: 0.96),
            boxShadow: AppShadows.softCard(brightness),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 20,
            color: isDark ? AppColors.mistWhite : AppColors.inkText,
          ),
        ),
      ),
    );
  }
}

class _TrustChip extends StatelessWidget {
  const _TrustChip({
    super.key,
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color fg = isDark ? AppColors.sageHighlight : AppColors.aegeanPetrol;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? AppColors.nightCard : AppColors.cardSurface,
        borderRadius: BorderRadius.circular(99),
        boxShadow: AppShadows.softCard(theme.brightness),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: fg),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: isDark ? AppColors.darkInkText : AppColors.inkText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LibraryBentoCard extends StatelessWidget {
  const _LibraryBentoCard({
    super.key,
    required this.spec,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.countSuffix,
    required this.onTap,
  });

  final _LibraryModuleSpec spec;
  final String title;
  final String subtitle;
  final int? count;
  final String countSuffix;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;
    final Color accentFg =
        isDark ? AppColors.sageHighlight : AppColors.aegeanPetrol;

    return AppTactileScale(
      borderRadius: 22,
      pressedScale: 0.97,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: isDark ? AppColors.nightCard : AppColors.cardSurface,
          borderRadius: BorderRadius.circular(22),
          boxShadow: AppShadows.softCard(brightness),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkSoftSurface
                        : AppColors.lightSoftSurface,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  alignment: Alignment.center,
                  child: AppSvgIcon(spec.icon, size: 25),
                ),
                const Spacer(),
                if (count != null && count! > 0)
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: accentFg.withValues(alpha: isDark ? 0.16 : 0.10),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$count $countSuffix',
                          maxLines: 1,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: accentFg,
                            fontWeight: FontWeight.w700,
                            fontSize: 10.5,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const Spacer(),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: isDark ? AppColors.darkMutedText : AppColors.lightMutedText,
                fontSize: 11.5,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Seçilen İlim Kütüphanesi modülünü aramalı, yer imili ve %100 `Kaynak:` rozetli sunar.
/// `libraryKavramlar` için A–Z harf çubuğu, 7 disiplin filtresi ve tıklanabilir `İlgili Kavramlar`
/// bağlantılarıyla tam donanımlı **İslami Sözlük** deneyimi sunar.
class LibraryModuleReaderScreen extends ConsumerStatefulWidget {
  const LibraryModuleReaderScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.moduleKey,
    this.initialArticleId,
  });

  final String title;
  final String subtitle;
  final AppSvgIconName icon;
  final ContentModuleKey moduleKey;
  final String? initialArticleId;

  @override
  ConsumerState<LibraryModuleReaderScreen> createState() =>
      _LibraryModuleReaderScreenState();
}

typedef _LibraryModuleReaderScreen = LibraryModuleReaderScreen;

const List<String> _kDictionaryDisciplines = <String>[
  'ALL',
  'Akaid',
  'Fıkıh',
  'Tefsir',
  'Hadis',
  'Tasavvuf',
  'Siyer',
  'Ahlak',
];

const List<String> _kTurkishAlphabet = <String>[
  'ALL',
  'A', 'B', 'C', 'Ç', 'D', 'E', 'F', 'G', 'H', 'I', 'İ',
  'K', 'L', 'M', 'N', 'O', 'Ö', 'P', 'R', 'S', 'Ş', 'T',
  'U', 'Ü', 'V', 'Y', 'Z',
];

FavoriteItemType _favoriteTypeForModule(ContentModuleKey mk) {
  switch (mk) {
    case ContentModuleKey.librarySiyer:
      return FavoriteItemType.siyer;
    case ContentModuleKey.libraryHadis40:
      return FavoriteItemType.hadis;
    case ContentModuleKey.librarySahabeAlimler:
      return FavoriteItemType.sahabe;
    case ContentModuleKey.libraryKavramlar:
      return FavoriteItemType.kavram;
    case ContentModuleKey.libraryIlmihalFikih:
      return FavoriteItemType.ilmihal;
    default:
      return FavoriteItemType.soz;
  }
}

class _LibraryModuleReaderScreenState
    extends ConsumerState<LibraryModuleReaderScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _listScrollCtrl = ScrollController();
  List<LibraryArticle> _articles = const <LibraryArticle>[];
  Map<String, LibraryArticle> _articleById = const <String, LibraryArticle>{};
  bool _loading = true;
  String _query = '';
  String _selectedDiscipline = 'ALL';
  String _selectedLetter = 'ALL';
  final Set<String> _expandedIds = <String>{};

  bool get _isDictionary =>
      widget.moduleKey == ContentModuleKey.libraryKavramlar;

  /// Yalnızca Siyer-i Nebî, 40 Hadis Türkçe Meal/Şerh ve Sahabe & Âlimler
  /// için kişisel sesli anlatım kategorisi döner (Kur'an/Zamm-ı Sûre kesin hariç).
  String? get _narrationCategory {
    return switch (widget.moduleKey) {
      ContentModuleKey.librarySiyer => 'siyer',
      ContentModuleKey.libraryHadis40 => 'hadis_40',
      ContentModuleKey.librarySahabeAlimler => 'sahabe_alimler',
      _ => null,
    };
  }

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _listScrollCtrl.dispose();
    super.dispose();
  }

  String _normTr(String s) {
    return s
        .replaceAll('İ', 'i')
        .replaceAll('I', 'ı')
        .replaceAll('Â', 'a')
        .replaceAll('â', 'a')
        .replaceAll('Î', 'i')
        .replaceAll('î', 'i')
        .replaceAll('Û', 'u')
        .replaceAll('û', 'u')
        .toLowerCase()
        .trim();
  }

  String _initialLetterTr(String title) {
    final String t = title.trim();
    if (t.isEmpty) return '';
    final String first = t[0];
    return switch (first) {
      'Â' || 'â' || 'a' => 'A',
      'Î' || 'î' || 'i' => 'İ',
      'Û' || 'û' || 'u' => 'U',
      'ı' => 'I',
      'ç' => 'Ç',
      'ğ' => 'G',
      'ö' => 'Ö',
      'ş' => 'Ş',
      'ü' => 'Ü',
      _ => first.toUpperCase(),
    };
  }

  Future<void> _load() async {
    final String lang = ref.read(appLanguageProvider).code;
    final List<LibraryArticle> list = await ref
        .read(contentRepositoryProvider)
        .loadLibraryArticles(widget.moduleKey, langCode: lang);
    if (!mounted) return;
    final List<LibraryArticle> ordered = List<LibraryArticle>.from(list);
    if (_isDictionary) {
      ordered.sort(
        (LibraryArticle a, LibraryArticle b) =>
            _normTr(a.title).compareTo(_normTr(b.title)),
      );
    }
    final String? targetId = widget.initialArticleId;
    if (targetId != null && targetId.isNotEmpty) {
      final int idx = ordered.indexWhere((LibraryArticle a) => a.id == targetId);
      if (idx > 0) {
        final LibraryArticle found = ordered.removeAt(idx);
        ordered.insert(0, found);
      }
    }
    setState(() {
      _articles = ordered;
      _articleById = <String, LibraryArticle>{
        for (final LibraryArticle a in ordered) a.id: a,
      };
      _loading = false;
      if (targetId != null && targetId.isNotEmpty) {
        _expandedIds.add(targetId);
      } else if (ordered.isNotEmpty) {
        _expandedIds.add(ordered.first.id);
      }
    });
  }

  void _jumpToRelatedConcept(String targetId) {
    final LibraryArticle? target = _articleById[targetId];
    if (target == null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedDiscipline = 'ALL';
      _selectedLetter = 'ALL';
      _query = '';
      _searchCtrl.clear();
      _articles = List<LibraryArticle>.from(_articles)
        ..removeWhere((LibraryArticle a) => a.id == targetId)
        ..insert(0, target);
      _expandedIds
        ..clear()
        ..add(targetId);
    });
    if (_listScrollCtrl.hasClients) {
      _listScrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  List<LibraryArticle> get _filtered {
    final String q = _normTr(_query);
    return _articles.where((LibraryArticle a) {
      if (_isDictionary &&
          _selectedDiscipline != 'ALL' &&
          a.category != _selectedDiscipline) {
        return false;
      }
      if (_isDictionary &&
          _selectedLetter != 'ALL' &&
          _initialLetterTr(a.title) != _selectedLetter) {
        return false;
      }
      if (q.isEmpty) return true;
      return _normTr(a.title).contains(q) ||
          a.arabic.contains(_query.trim()) ||
          _normTr(a.rootMeaning).contains(q) ||
          _normTr(a.summary).contains(q) ||
          _normTr(a.body).contains(q) ||
          _normTr(a.scriptureBasis).contains(q) ||
          _normTr(a.dailyExample).contains(q) ||
          _normTr(a.commentary).contains(q) ||
          _normTr(a.era).contains(q) ||
          _normTr(a.category).contains(q) ||
          _normTr(a.source).contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;
    final Color accentFg =
        isDark ? AppColors.sageHighlight : AppColors.aegeanPetrol;
    final List<LibraryArticle> visible = _filtered;

    return Scaffold(
      key: ValueKey<String>('library_reader_${widget.moduleKey.key}'),
      backgroundColor: isDark ? AppColors.nightGround : AppColors.marbleScaffold,
      body: AmbientGeometricBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppTheme.pageHorizontalPadding,
                  10,
                  AppTheme.pageHorizontalPadding,
                  10,
                ),
                child: Row(
                  children: [
                    _CircleHeaderBtn(
                      icon: Icons.arrow_back_rounded,
                      tooltip:
                          MaterialLocalizations.of(context).backButtonTooltip,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 12),
                    AppSvgIcon(widget.icon, size: 26),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            widget.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: isDark
                                  ? AppColors.darkMutedText
                                  : AppColors.lightMutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.pageHorizontalPadding,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.nightCard : AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppShadows.softCard(brightness),
                  ),
                  child: TextField(
                    key: const ValueKey<String>('library_reader_search'),
                    controller: _searchCtrl,
                    onChanged: (String v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: _isDictionary
                          ? l10n.t('dictSearchHint')
                          : l10n.t('libSearchHint'),
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                            ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
              ),
              if (_isDictionary) ...[
                const SizedBox(height: 10),
                // 7 Disiplin Çipleri (Akaid, Fıkıh, Tefsir, Hadis, Tasavvuf, Siyer, Ahlak)
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    key: const ValueKey<String>('dict_disciplines_bar'),
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.pageHorizontalPadding,
                    ),
                    itemCount: _kDictionaryDisciplines.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 7),
                    itemBuilder: (_, int i) {
                      final String d = _kDictionaryDisciplines[i];
                      return AppPillChip(
                        key: ValueKey<String>('dict_discipline_$d'),
                        label: d == 'ALL' ? l10n.t('dictAllDisciplines') : d,
                        selected: _selectedDiscipline == d,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedDiscipline = d);
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                // A–Z Türkçe Alfabetik Hızlı Harf Çubuğu
                SizedBox(
                  height: 32,
                  child: ListView.separated(
                    key: const ValueKey<String>('dict_alphabet_bar'),
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.pageHorizontalPadding,
                    ),
                    itemCount: _kTurkishAlphabet.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 5),
                    itemBuilder: (_, int i) {
                      final String ch = _kTurkishAlphabet[i];
                      final bool active = _selectedLetter == ch;
                      return GestureDetector(
                        key: ValueKey<String>('dict_alpha_$ch'),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedLetter = ch);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: EdgeInsets.symmetric(
                            horizontal: ch == 'ALL' ? 11 : 9,
                          ),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.sagePrimary
                                : (isDark
                                    ? AppColors.nightCard
                                    : AppColors.cardSurface),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            ch == 'ALL' ? l10n.t('dictAllDisciplines') : ch,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: active
                                  ? Colors.white
                                  : (isDark
                                      ? AppColors.darkMutedText
                                      : AppColors.lightMutedText),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : visible.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                l10n.t('libNoResults'),
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                          )
                        : ListView.separated(
                            controller: _listScrollCtrl,
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              AppTheme.pageHorizontalPadding,
                              2,
                              AppTheme.pageHorizontalPadding,
                              28,
                            ),
                            itemCount: visible.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: AppTheme.cardGap),
                            itemBuilder: (BuildContext context, int index) {
                              final LibraryArticle a = visible[index];
                              final bool expanded = _expandedIds.contains(a.id);
                              final String metaTag = a.year.isNotEmpty
                                  ? '${a.year}${a.era.isNotEmpty ? ' · ${a.era}' : ''}'
                                  : (a.number != null
                                      ? '#${a.number}'
                                      : (a.era.isNotEmpty
                                          ? a.era
                                          : a.category));

                              return Container(
                                key: ValueKey<String>('library_article_${a.id}'),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.nightCard
                                      : AppColors.cardSurface,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: AppShadows.softCard(brightness),
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  borderRadius: BorderRadius.circular(20),
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      setState(() {
                                        if (expanded) {
                                          _expandedIds.remove(a.id);
                                        } else {
                                          _expandedIds.add(a.id);
                                        }
                                      });
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    if (metaTag.isNotEmpty) ...[
                                                      Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 9,
                                                          vertical: 3,
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: accentFg
                                                              .withValues(
                                                            alpha: isDark
                                                                ? 0.18
                                                                : 0.11,
                                                          ),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(99),
                                                        ),
                                                        child: Text(
                                                          metaTag,
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: theme.textTheme
                                                              .labelSmall
                                                              ?.copyWith(
                                                            color: accentFg,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            fontFeatures: AppTheme
                                                                .tabularFigures,
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(height: 8),
                                                    ],
                                                    Text(
                                                      a.title,
                                                      style: theme
                                                          .textTheme.titleMedium
                                                          ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        height: 1.25,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Builder(
                                                builder: (BuildContext ctx) {
                                                  final FavoriteItemType fType =
                                                      _favoriteTypeForModule(
                                                    widget.moduleKey,
                                                  );
                                                  final FavoritesState favs =
                                                      ref.watch(
                                                    favoritesControllerProvider,
                                                  );
                                                  final bool isSaved =
                                                      favs.contains(
                                                    a.id,
                                                    fType,
                                                  );
                                                  return Tooltip(
                                                    message: isSaved
                                                        ? l10n.t(
                                                            'libBookmarkedTooltip',
                                                          )
                                                        : l10n.t(
                                                            'libBookmarkTooltip',
                                                          ),
                                                    child: InkWell(
                                                      key: ValueKey<String>(
                                                        'library_bookmark_${a.id}',
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        99,
                                                      ),
                                                      onTap: () async {
                                                        HapticFeedback
                                                            .selectionClick();
                                                        final String rawBody = a
                                                                .body
                                                                .isNotEmpty
                                                            ? a.body
                                                            : a.summary;
                                                        final String fullBody =
                                                            a.arabic.isNotEmpty
                                                                ? '${a.arabic}\n\n$rawBody'
                                                                : rawBody;
                                                        final bool added =
                                                            await ref
                                                                .read(
                                                                  favoritesControllerProvider
                                                                      .notifier,
                                                                )
                                                                .toggleFavorite(
                                                                  itemId: a.id,
                                                                  itemType:
                                                                      fType,
                                                                  title:
                                                                      a.title,
                                                                  body: fullBody,
                                                                  sourceRef:
                                                                      a.source,
                                                                );
                                                        if (!ctx.mounted) {
                                                          return;
                                                        }
                                                        showAppSnackBar(
                                                          ctx,
                                                          added
                                                              ? l10n.t(
                                                                  'ilmihalSavedToast',
                                                                )
                                                              : l10n.t(
                                                                  'ilmihalRemovedToast',
                                                                ),
                                                          isSuccess: added,
                                                        );
                                                      },
                                                      child: Container(
                                                        width: 34,
                                                        height: 34,
                                                        decoration:
                                                            BoxDecoration(
                                                          shape:
                                                              BoxShape.circle,
                                                          color: isDark
                                                              ? AppColors
                                                                  .darkSoftSurface
                                                              : AppColors
                                                                  .lightSoftSurface,
                                                        ),
                                                        alignment:
                                                            Alignment.center,
                                                        child: Icon(
                                                          isSaved
                                                              ? Icons
                                                                  .bookmark_rounded
                                                              : Icons
                                                                  .bookmark_outline_rounded,
                                                          size: 16,
                                                          color: isSaved
                                                              ? accentFg
                                                              : (isDark
                                                                  ? AppColors
                                                                      .darkMutedText
                                                                  : AppColors
                                                                      .lightMutedText),
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ),
                                              const SizedBox(width: 6),
                                              QuickShareIconButton(
                                                size: 34,
                                                iconSize: 16,
                                                payload: QuickSharePayload(
                                                  categoryLabel: widget.title,
                                                  title: a.title,
                                                  body: a.arabic.isNotEmpty
                                                      ? '${a.arabic}\n\n${a.body}'
                                                      : a.body,
                                                  sourceRef: a.source,
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (a.arabic.isNotEmpty) ...[
                                            const SizedBox(height: 10),
                                            Container(
                                              padding: const EdgeInsets.all(12),
                                              decoration: BoxDecoration(
                                                color: isDark
                                                    ? AppColors.darkSoftSurface
                                                    : AppColors.lightSoftSurface,
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                              ),
                                              child: Directionality(
                                                textDirection: TextDirection.rtl,
                                                child: Text(
                                                  a.arabic,
                                                  textAlign: TextAlign.right,
                                                  style: AppTheme.arabicScriptStyle(
                                                    fontSize: 20,
                                                    height: 1.85,
                                                    color: isDark
                                                        ? AppColors.darkInkText
                                                        : AppColors.inkText,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                          if (a.summary.isNotEmpty) ...[
                                            const SizedBox(height: 8),
                                            Text(
                                              a.summary,
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                height: 1.44,
                                                color: isDark
                                                    ? AppColors.darkInkText
                                                    : AppColors.inkText,
                                              ),
                                            ),
                                          ],
                                          if (expanded ||
                                              a.summary.isEmpty) ...[
                                            if (a.rootMeaning.isNotEmpty) ...[
                                              const SizedBox(height: 10),
                                              Text(
                                                l10n.t('dictRootMeaningLabel'),
                                                style: theme.textTheme.labelSmall
                                                    ?.copyWith(
                                                  color: accentFg,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                a.rootMeaning,
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(height: 1.45),
                                              ),
                                            ],
                                            const SizedBox(height: 8),
                                            if (_narrationCategory != null)
                                              NarrationPlayerBar(
                                                itemId: a.id,
                                                category: _narrationCategory!,
                                                title: a.title,
                                                compact: true,
                                                margin: const EdgeInsets.only(
                                                  bottom: 10,
                                                ),
                                              ),
                                            if (_isDictionary) ...[
                                              Text(
                                                l10n.t('dictTermMeaningLabel'),
                                                style: theme.textTheme.labelSmall
                                                    ?.copyWith(
                                                  color: accentFg,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                            ],
                                            Text(
                                              a.body,
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                fontSize: 13.5,
                                                height: 1.52,
                                                color: isDark
                                                    ? AppColors.darkMutedText
                                                    : AppColors.lightMutedText,
                                              ),
                                            ),
                                            if (a.scriptureBasis.isNotEmpty) ...[
                                              const SizedBox(height: 10),
                                              Container(
                                                padding:
                                                    const EdgeInsets.all(10),
                                                decoration: BoxDecoration(
                                                  color: accentFg.withValues(
                                                    alpha: isDark ? 0.12 : 0.08,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      l10n.t(
                                                        'dictScriptureLabel',
                                                      ),
                                                      style: theme
                                                          .textTheme.labelSmall
                                                          ?.copyWith(
                                                        color: accentFg,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      a.scriptureBasis,
                                                      style: theme
                                                          .textTheme.bodySmall
                                                          ?.copyWith(
                                                        height: 1.42,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                            if (a.dailyExample.isNotEmpty) ...[
                                              const SizedBox(height: 8),
                                              Text(
                                                l10n.t('dictDailyExampleLabel'),
                                                style: theme.textTheme.labelSmall
                                                    ?.copyWith(
                                                  color:
                                                      AppColors.slateBluePrimary,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                a.dailyExample,
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(height: 1.44),
                                              ),
                                            ],
                                            if (a.relatedIds.isNotEmpty &&
                                                _isDictionary) ...[
                                              const SizedBox(height: 10),
                                              Text(
                                                l10n.t('dictRelatedLabel'),
                                                style: theme.textTheme.labelSmall
                                                    ?.copyWith(
                                                  color: accentFg,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Wrap(
                                                spacing: 6,
                                                runSpacing: 6,
                                                children: [
                                                  for (final String rid
                                                      in a.relatedIds)
                                                    if (_articleById
                                                        .containsKey(rid))
                                                      AppPillChip(
                                                        key: ValueKey<String>(
                                                          'dict_related_${a.id}_$rid',
                                                        ),
                                                        label:
                                                            _articleById[rid]!
                                                                .title,
                                                        selected: false,
                                                        onTap: () =>
                                                            _jumpToRelatedConcept(
                                                          rid,
                                                        ),
                                                      ),
                                                ],
                                              ),
                                            ],
                                            if (a.commentary.isNotEmpty) ...[
                                              const SizedBox(height: 10),
                                              Container(
                                                padding:
                                                    const EdgeInsets.all(11),
                                                decoration: BoxDecoration(
                                                  color: accentFg.withValues(
                                                    alpha:
                                                        isDark ? 0.12 : 0.08,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      l10n.t(
                                                        'libCommentaryLabel',
                                                      ),
                                                      style: theme
                                                          .textTheme.labelSmall
                                                          ?.copyWith(
                                                        color: accentFg,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 3),
                                                    Text(
                                                      a.commentary,
                                                      style: theme
                                                          .textTheme.bodySmall
                                                          ?.copyWith(
                                                        height: 1.44,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ],
                                          const SizedBox(height: 12),
                                          // Zorunlu birincil kaynak rozeti
                                          Container(
                                            key: ValueKey<String>(
                                              'library_source_${a.id}',
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isDark
                                                  ? AppColors.darkSoftSurface
                                                  : AppColors.lightSoftSurface,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                    top: 1,
                                                  ),
                                                  child: Icon(
                                                    Icons.verified_outlined,
                                                    size: 14,
                                                    color: accentFg,
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                Expanded(
                                                  child: Text(
                                                    '${l10n.t('sourceLabelPrefix')}: ${a.source}',
                                                    style: theme
                                                        .textTheme.labelSmall
                                                        ?.copyWith(
                                                      color: isDark
                                                          ? AppColors
                                                              .darkMutedText
                                                          : AppColors
                                                              .lightMutedText,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      height: 1.32,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
