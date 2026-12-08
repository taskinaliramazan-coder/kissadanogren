import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/services/content_repository.dart';
import '../../core/services/remote_sync_service.dart';
import '../../core/sharing/share_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_visual_kit.dart';
import '../../core/time/clock_provider.dart';
import '../../core/widgets/app_svg_icons.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../core/widgets/pattern_painters.dart';
import '../../core/widgets/share_card_studio.dart';
import '../favorites/favorites_provider.dart';
import '../friday_messages/friday_messages_screen.dart';
import '../games/dinimi_ogreniyorum/dinimi_ogreniyorum_screen.dart';
import '../games/elifba/elifba_screen.dart';
import '../kissa/kissa_library_screen.dart';
import '../library/ilim_kutuphanesi_screen.dart';
import '../library/yerli_rehber_screen.dart';

/// Geriye dönük uyumluluk için `Keşfet` alt sekme sağlayıcısı korunur.
class ExploreSubTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) {
    state = index.clamp(0, 2);
  }
}

final exploreSubTabProvider = NotifierProvider<ExploreSubTabNotifier, int>(
  ExploreSubTabNotifier.new,
);

/// Keşfet yatay filtre kategorileri (`Tümü`, `Huzur`, `Şükür`, `Sabır`, `Tevekkül`).
enum _ExploreFilter {
  all('exploreFilterAll', <String>[]),
  peace('exploreFilterPeace', <String>['huzursuz', 'kaygili', 'Merhamet']),
  gratitude('exploreFilterGratitude', <String>['sukurlu', 'umutlu', 'Vefa']),
  patience('exploreFilterPatience', <String>['Sabır', 'yorgun', 'Adalet']),
  trust('exploreFilterTrust', <String>['Tevekkül', 'İlim', 'umutlu']);

  const _ExploreFilter(this.l10nKey, this.matchTags);
  final String l10nKey;
  final List<String> matchTags;
}

/// Referans `Keşfet` ekranı:
/// - Üstte başlık (`Keşfet`) + dairesel buzlu arama butonu
/// - Yatay filtre çipleri (`Tümü`, `Huzur`, `Şükür`, `Sabır`, `Tevekkül`)
/// - Ortada adaçayı-mavi gradientli `Günün Kıssası` Hero kartı (sağ üstte tek paylaş ikonu)
/// - Altında 2×2 Bento ızgarası: `Cuma Mesajları`, `Tefekkür & Hâl`, `Dinimi Öğreniyorum`, `Elif-Ba`.
class ExploreHubScreen extends ConsumerStatefulWidget {
  const ExploreHubScreen({super.key});

  @override
  ConsumerState<ExploreHubScreen> createState() => _ExploreHubScreenState();
}

class _ExploreHubScreenState extends ConsumerState<ExploreHubScreen> {
  _ExploreFilter _activeFilter = _ExploreFilter.all;
  List<KissaStory> _stories = const <KissaStory>[];
  String _loadedLangCode = '';

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_loadStories);
  }

  Future<void> _loadStories() async {
    try {
      final String langCode = ref.read(appLanguageProvider).code;
      final Map<String, dynamic> raw = await ref
          .read(remoteSyncServiceProvider)
          .loadModuleJson(RemoteModuleKey.kissalar);
      if (!mounted) return;
      final List<KissaStory> parsed =
          (raw['stories'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map((Map<String, dynamic> m) => KissaStory.fromJson(m, langCode))
              .toList();
      setState(() {
        _stories = parsed;
        _loadedLangCode = langCode;
      });
    } catch (_) {}
  }

  KissaStory _pickHeroStory(DateTime now, AppLanguage lang) {
    if (_stories.isEmpty) {
      return KissaStory(
        id: 'fallback_sevr',
        category: 'asr_i_saadet',
        classification: 'Sahih Kaynak',
        topics: const <String>['Tevekkül', 'Sabır'],
        moods: const <String>['kaygili', 'huzursuz'],
        readMinutes: 2,
        title: switch (lang) {
          AppLanguage.tr => "Sevr Mağarası'nda Tevekkül",
          AppLanguage.en => 'Trust in the Cave of Thawr',
          AppLanguage.de => 'Gottvertrauen in der Höhle Thaur',
          AppLanguage.ar => 'التوكل في غار ثور',
        },
        body: switch (lang) {
          AppLanguage.tr =>
            'Korku anında kalbe inen sekînet ve teslimiyet: "Üzülme, şüphesiz Allah bizimle beraberdir." (Tevbe, 9:40)',
          AppLanguage.en =>
            'Serenity and trust descending upon the heart in times of fear: "Do not grieve; indeed Allah is with us." (At-Tawbah, 9:40)',
          AppLanguage.de =>
            'Ruhe und Hingabe im Augenblick der Sorge: „Sei nicht traurig, gewiss ist Allah mit uns.“ (At-Tauba, 9:40)',
          AppLanguage.ar =>
            'السكينة والتسليم حين يشتد الخوف: ﴿لَا تَحْزَنْ إِنَّ اللَّهَ مَعَنَا﴾ (التوبة: ٤٠).',
        },
        sourceRef: 'Tevbe Suresi, 9:40 · Sahîh-i Buhârî',
      );
    }

    List<KissaStory> pool = _stories;
    if (_activeFilter != _ExploreFilter.all) {
      final List<KissaStory> matched = _stories.where((KissaStory s) {
        for (final String tag in _activeFilter.matchTags) {
          if (s.topics.contains(tag) || s.moods.contains(tag)) return true;
        }
        return false;
      }).toList();
      if (matched.isNotEmpty) pool = matched;
    }

    final int dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays.abs();
    return pool[dayOfYear % pool.length];
  }

  void _openSearchSheet(AppL10n l10n) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (_) => _ExploreStorySearchSheet(stories: _stories, l10n: l10n),
    );
  }

  void _openAllStories(AppL10n l10n) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(l10n.t('exploreKissalar'))),
          body: const SafeArea(child: KissaLibraryScreen()),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLanguage lang = ref.watch(appLanguageProvider);
    if (_loadedLangCode.isNotEmpty && _loadedLangCode != lang.code) {
      Future<void>.microtask(_loadStories);
    }
    final AppL10n l10n = AppL10n(lang);
    final DateTime now = ref.watch(clockProvider)();
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;
    final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final double bentoHeight = textScale > 1.15 ? 148.0 : 128.0;

    final KissaStory heroStory = _pickHeroStory(now, lang);
    final String heroExcerpt = heroStory.body
        .replaceAll('\n', ' ')
        .trim();

    return ListView(
      key: const ValueKey<String>('explore_hub_screen'),
      padding: const EdgeInsetsDirectional.fromSTEB(0, 10, 0, 112),
      children: [
        // 1) Üst başlık (`Keşfet`) + dairesel buzlu arama butonu
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.pageHorizontalPadding,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.t('tabExplore'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Tooltip(
                message: l10n.t('search'),
                child: AppTactileScale(
                  key: const ValueKey<String>('explore_search_button'),
                  borderRadius: 99,
                  pressedScale: 0.92,
                  onTap: () => _openSearchSheet(l10n),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDark
                          ? AppColors.darkSoftSurface.withValues(alpha: 0.88)
                          : AppColors.cardSurface.withValues(alpha: 0.94),
                      boxShadow: AppShadows.softCard(brightness),
                    ),
                    alignment: Alignment.center,
                    child: const PremiumIcon(
                      PremiumIconId.sozlukArama,
                      size: 28,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // 2) Yatay Filtre Çipleri (`Tümü`, `Huzur`, `Şükür`, `Sabır`, `Tevekkül`)
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.pageHorizontalPadding,
            ),
            children: [
              for (final _ExploreFilter f in _ExploreFilter.values) ...[
                AppPillChip(
                  key: ValueKey<String>('explore_filter_${f.name}'),
                  label: l10n.t(f.l10nKey),
                  selected: _activeFilter == f,
                  onTap: () => setState(() => _activeFilter = f),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),

        const SizedBox(height: 16),

        // 3) Adaçayı-Mavi Gradientli `Günün Kıssası` Hero Kartı
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.pageHorizontalPadding,
          ),
          child: AppTactileScale(
            key: const ValueKey<String>('explore_daily_story_hero'),
            borderRadius: 24,
            pressedScale: 0.985,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => KissaReaderScreen(story: heroStory),
                ),
              );
            },
            child: Container(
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
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: 0.34,
                          child: Image.asset(
                            AppVisualKit.cardKissaHikmet,
                            fit: BoxFit.cover,
                            filterQuality: FilterQuality.medium,
                            gaplessPlayback: true,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    ),
                    const Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: CornerGirihPainter(
                            color: Colors.white,
                            opacity: 0.11,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      l10n.t('exploreDailyStoryBadge'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.labelMedium?.copyWith(
                                        color: AppColors.cardSurface,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              QuickShareIconButton(
                                key: const ValueKey<String>(
                                  'explore_hero_share_icon',
                                ),
                                size: 36,
                                iconSize: 18,
                                onGradient: true,
                                payload: QuickSharePayload(
                                  categoryLabel:
                                      l10n.t('exploreDailyStoryBadge'),
                                  title: heroStory.title,
                                  body: heroStory.hisseler.isNotEmpty
                                      ? heroStory.hisseler.first
                                      : heroExcerpt,
                                  sourceRef: heroStory.sourceRef,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            heroStory.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                              color: AppColors.cardSurface,
                              height: 1.22,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            heroExcerpt,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.88),
                              height: 1.42,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  '${heroStory.readMinutes} ${l10n.t('exploreReadMinSuffix')} · ${heroStory.classification}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: AppColors.cardSurface,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                key: const ValueKey<String>(
                                  'explore_all_stories_btn',
                                ),
                                onTap: () => _openAllStories(l10n),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    '${l10n.t('exploreAllStoriesBtn')} →',
                                    maxLines: 1,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: AppColors.cardSurface,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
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
        ),

        const SizedBox(height: 18),

        // Bölüm 1 Başlığı: Öğren & Paylaş
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.pageHorizontalPadding,
          ),
          child: Row(
            children: [
              Text(
                l10n.t('exploreSectionDiscover'),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: isDark
                      ? AppColors.darkMutedText
                      : AppColors.lightMutedText,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // 4) 2×2 Çerçevesiz Bento Izgarası:
        //    Cuma Mesajları | Tefekkür & Hâl | Dinimi Öğreniyorum | Elif-Ba
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.pageHorizontalPadding,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: bentoHeight,
                      child: _ExploreBentoTile(
                        key: const ValueKey<String>('explore_bento_friday'),
                        title: l10n.t('fridayMessagesTitle'),
                        subtitle: l10n.t('exploreCardFridaySub'),
                        icon: AppSvgIconName.fridayCards,
                        surfaceVariant: 0,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const FridayMessagesScreen(),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.cardGap),
                  Expanded(
                    child: SizedBox(
                      height: bentoHeight,
                      child: _ExploreBentoTile(
                        key: const ValueKey<String>('explore_bento_reflection'),
                        title: l10n.t('exploreReflection'),
                        subtitle: l10n.t('exploreCardReflectionSub'),
                        icon: AppSvgIconName.lantern,
                        surfaceVariant: 1,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ReflectionMoodScreen(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.cardGap),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: bentoHeight,
                      child: _ExploreBentoTile(
                        key: const ValueKey<String>('explore_bento_dinimi'),
                        title: l10n.t('moduleDinimiTitle'),
                        subtitle: l10n.t('exploreCardDinimiSub'),
                        icon: AppSvgIconName.bookStar,
                        surfaceVariant: 1,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const DinimiOgreniyorumScreen(),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.cardGap),
                  Expanded(
                    child: SizedBox(
                      height: bentoHeight,
                      child: _ExploreBentoTile(
                        key: const ValueKey<String>('explore_bento_elifba'),
                        title: l10n.t('moduleElifbaTitle'),
                        subtitle: l10n.t('exploreCardElifbaSub'),
                        icon: AppSvgIconName.elifbaScroll,
                        surfaceVariant: 0,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ElifbaScreen(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              // Bölüm 2 Başlığı: Başvuru & Rehberler
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  l10n.t('exploreSectionReference'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: isDark
                        ? AppColors.darkMutedText
                        : AppColors.lightMutedText,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // 4b) Öne Çıkan İslami Sözlük Vitrini (Doğrudan 1 dokunuş · A–Z & 7 Disiplin)
              AppStandardCard(
                key: const ValueKey<String>('explore_open_dictionary_card'),
                surfaceVariant: 1,
                showCornerMotif: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 15,
                ),
                borderRadius: 22,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => LibraryModuleReaderScreen(
                      title: l10n.t('libModKavramTitle'),
                      subtitle: l10n.t('libModKavramSub'),
                      icon: AppSvgIconName.libKavram,
                      moduleKey: ContentModuleKey.libraryKavramlar,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: AlignmentDirectional.topStart,
                          end: AlignmentDirectional.bottomEnd,
                          colors: AppColors.primaryGradient,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: const AppSvgIcon(
                        AppSvgIconName.libKavram,
                        size: 26,
                        onGradient: true,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.t('libModKavramTitle'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.t('exploreSozlukSub'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: isDark
                                  ? AppColors.darkMutedText
                                  : AppColors.lightMutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.sagePrimary.withValues(
                          alpha: isDark ? 0.24 : 0.12,
                        ),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        l10n.t('exploreSozlukQuickTag'),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isDark
                              ? AppColors.sageHighlight
                              : AppColors.sagePrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTheme.cardGap),
              // 5) Tek dokunuşluk Geniş İlim Kütüphanesi giriş kartı (0px çerçeve)
              AppTactileScale(
                key: const ValueKey<String>('explore_open_library_card'),
                borderRadius: 22,
                pressedScale: 0.98,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const IlimKutuphanesiScreen(),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 15,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.nightCard : AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: AppShadows.softCard(brightness),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkSoftSurface
                              : AppColors.lightSoftSurface,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: const AppSvgIcon(
                          AppSvgIconName.libraryHub,
                          size: 27,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.t('libraryScreenTitle'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.t('exploreLibraryBannerSub'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: isDark
                                    ? AppColors.darkMutedText
                                    : AppColors.lightMutedText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 22,
                        color: isDark
                            ? AppColors.sageHighlight
                            : AppColors.aegeanPetrol,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.cardGap),
              // 6) Pozitif Yerli & Milli Üretim Rehberi (0px çerçeve · komşu kart ton ayrımı)
              AppStandardCard(
                key: const ValueKey<String>('explore_open_yerli_card'),
                surfaceVariant: 1,
                showCornerMotif: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 15,
                ),
                borderRadius: 22,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const YerliRehberScreen(),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      child: const PremiumIcon(
                        PremiumIconId.yerliRehber,
                        size: 42,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.t('yerliGuideShortTitle'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.t('yerliGuideCardSub'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: isDark
                                  ? AppColors.darkMutedText
                                  : AppColors.lightMutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 22,
                      color: isDark
                          ? AppColors.sageHighlight
                          : AppColors.aegeanPetrol,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ExploreBentoTile extends StatelessWidget {
  const _ExploreBentoTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.surfaceVariant = 0,
  });

  final String title;
  final String subtitle;
  final AppSvgIconName icon;
  final VoidCallback onTap;
  final int surfaceVariant;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    return AppStandardCard(
      padding: const EdgeInsets.all(15),
      borderRadius: 20,
      surfaceVariant: surfaceVariant,
      showCornerMotif: true,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.22,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              AppSvgIcon(icon, size: 30),
            ],
          ),
          const Spacer(),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              color: isDark
                  ? AppColors.darkMutedText
                  : AppColors.lightMutedText,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExploreStorySearchSheet extends StatefulWidget {
  const _ExploreStorySearchSheet({
    required this.stories,
    required this.l10n,
  });

  final List<KissaStory> stories;
  final AppL10n l10n;

  @override
  State<_ExploreStorySearchSheet> createState() =>
      _ExploreStorySearchSheetState();
}

class _ExploreStorySearchSheetState extends State<_ExploreStorySearchSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String q = _query.trim().toLowerCase();
    final List<KissaStory> results = q.isEmpty
        ? widget.stories
        : widget.stories.where((KissaStory s) {
            return s.title.toLowerCase().contains(q) ||
                s.body.toLowerCase().contains(q) ||
                s.sourceRef.toLowerCase().contains(q) ||
                s.topics.any((String t) => t.toLowerCase().contains(q));
          }).toList();

    return AppBottomSheetShell(
      padding: const EdgeInsetsDirectional.fromSTEB(18, 10, 18, 20),
      child: SizedBox(
        height: 420,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const ValueKey<String>('explore_search_field'),
              autofocus: true,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: widget.l10n.t('exploreSearchHint'),
              ),
              onChanged: (String v) => setState(() => _query = v),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: results.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (BuildContext context, int i) {
                  final KissaStory s = results[i];
                  return AppStandardCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    borderRadius: 16,
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => KissaReaderScreen(story: s),
                        ),
                      );
                    },
                    child: Row(
                      children: [
                        const AppSvgIcon(AppSvgIconName.kissa, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${s.readMinutes} ${widget.l10n.t('exploreReadMinSuffix')} · ${s.sourceRef}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tüm ruh hâli rehberi ve manevi tefekkür deneyimini tek merkezde toplayan
/// `Tefekkür & Hâl` ekranı (`Keşfet` -> `Tefekkür & Hâl` Bento kartı).
class ReflectionMoodScreen extends ConsumerWidget {
  const ReflectionMoodScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('exploreReflection'))),
      body: AmbientGeometricBackdrop(
        patternOpacity: isDark ? 0.05 : 0.045,
        child: const SafeArea(
          top: false,
          child: _ReflectionMoodBody(
            key: ValueKey<String>('explore_view_reflection'),
          ),
        ),
      ),
    );
  }
}

class _ReflectionMoodBody extends ConsumerStatefulWidget {
  const _ReflectionMoodBody({super.key});

  @override
  ConsumerState<_ReflectionMoodBody> createState() =>
      _ReflectionMoodBodyState();
}

class _ReflectionMoodBodyState extends ConsumerState<_ReflectionMoodBody> {
  int _deckIndex = 0; // 0: Ayet, 1: Hadis, 2: Dua
  int _selectedMoodIndex = 0;
  bool _loading = false;
  bool _hasError = false;
  Map<String, dynamic> _dailyFeed = const <String, dynamic>{};
  List<Map<String, dynamic>> _rawStories = const <Map<String, dynamic>>[];

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load({bool showSpinner = false}) async {
    if (showSpinner && mounted) {
      setState(() {
        _loading = true;
        _hasError = false;
      });
    }
    try {
      final RemoteSyncService sync = ref.read(remoteSyncServiceProvider);
      final Map<String, dynamic> feed =
          await sync.loadModuleJson(RemoteModuleKey.dailyFeed);
      final Map<String, dynamic> kissaJson =
          await sync.loadModuleJson(RemoteModuleKey.kissalar);
      if (!mounted) return;
      setState(() {
        _dailyFeed = feed;
        _rawStories =
            (kissaJson['stories'] as List<dynamic>? ?? const <dynamic>[])
                .whereType<Map<String, dynamic>>()
                .toList();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _hasError = _dailyFeed.isEmpty;
      });
    }
  }

  Map<String, dynamic> _pickDailyDeckItem(String listKey, DateTime now) {
    final Object? listObj = _dailyFeed[listKey];
    if (listObj is List && listObj.isNotEmpty) {
      final int dayOfYear =
          now.difference(DateTime(now.year, 1, 1)).inDays.abs();
      final Object? item = listObj[dayOfYear % listObj.length];
      if (item is Map<String, dynamic>) return item;
    }
    return switch (listKey) {
      'ayetler' => const <String, dynamic>{
          'id': 'fallback_ayet',
          'arabic': 'فَإِنَّ مَعَ الْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ الْعُسْرِ يُسْرًا',
          'title': 'Güçlükle Beraber Kolaylık',
          'body': <String, String>{
            'tr': 'Elbette güçlükle beraber şüphesiz bir kolaylık vardır.',
            'en': 'For indeed, with hardship will be ease.',
            'de': 'Wahrlich, mit der Erschwernis kommt die Erleichterung.',
            'ar': 'فَإِنَّ مَعَ الْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ الْعُسْرِ يُسْرًا',
          },
          'source_ref': 'İnşirah Suresi, 94:5-6 (Diyanet Meali)',
        },
      'hadisler' => const <String, dynamic>{
          'id': 'fallback_hadis',
          'arabic': 'إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ',
          'title': 'Ameller Niyetlere Göredir',
          'body': <String, String>{
            'tr':
                'Ameller ancak niyetlere göredir ve herkes için yalnızca niyet ettiği şey vardır.',
            'en': 'Actions are judged solely by intentions.',
            'de': 'Die Taten sind entsprechend den Absichten.',
            'ar': 'إنما الأعمال بالنيات وإنما لكل امرئ ما نوى.',
          },
          'source_ref': "Sahîh-i Buhârî, Bed'ü'l-Vahy, 1",
        },
      _ => const <String, dynamic>{
          'id': 'fallback_dua',
          'arabic':
              'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
          'title': 'Dünya ve Ahiret İyiliği Duası',
          'body': <String, String>{
            'tr':
                'Rabbimiz! Bize dünyada da iyilik ver, ahirette de iyilik ver ve bizi ateş azabından koru.',
            'en':
                'Our Lord, grant us good in this world and good in the Hereafter, and protect us from the Fire.',
            'de':
                'Unser Herr, gib uns im Diesseits Gutes und im Jenseits Gutes und bewahre uns vor der Strafe des Feuers.',
            'ar':
                'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
          },
          'source_ref': 'Bakara Suresi, 2:201',
        },
    };
  }

  KissaStory? _findStory(String? id, String langCode) {
    if (id == null || id.isEmpty) return null;
    for (final Map<String, dynamic> raw in _rawStories) {
      if ((raw['id'] ?? '').toString() == id) {
        return KissaStory.fromJson(raw, langCode);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final AppLanguage lang = ref.watch(appLanguageProvider);
    final AppL10n l10n = AppL10n(lang);
    final DateTime now = ref.watch(clockProvider)();
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final FavoritesState favState = ref.watch(favoritesControllerProvider);

    if (_loading && _dailyFeed.isEmpty) {
      return const AppLoadingState();
    }
    if (_hasError) {
      return AppErrorRetryState(onRetry: () => _load(showSpinner: true));
    }

    final List<({String key, String label, FavoriteItemType favType})> deckTabs =
        <({String key, String label, FavoriteItemType favType})>[
      (key: 'ayetler', label: l10n.t('deckAyet'), favType: FavoriteItemType.ayet),
      (
        key: 'hadisler',
        label: l10n.t('deckHadis'),
        favType: FavoriteItemType.hadis,
      ),
      (key: 'dualar', label: l10n.t('deckDua'), favType: FavoriteItemType.soz),
    ];
    final FavoriteItemType activeFavType = deckTabs[_deckIndex].favType;
    final Map<String, dynamic> activeItem =
        _pickDailyDeckItem(deckTabs[_deckIndex].key, now);
    final String itemId = (activeItem['id'] ?? 'deck_$_deckIndex').toString();
    final String itemArabic = (activeItem['arabic'] ?? '').toString();
    final String itemTitle =
        RemoteSyncService.pickLocalized(activeItem['title'], lang.code);
    final String itemBody =
        RemoteSyncService.pickLocalized(activeItem['body'], lang.code);
    final String itemRef = (activeItem['source_ref'] ?? '').toString();
    final bool isSaved = favState.contains(itemId, activeFavType);

    final List<Map<String, dynamic>> moods =
        (_dailyFeed['mood_guide'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .toList();
    final Map<String, dynamic>? activeMood = moods.isEmpty
        ? null
        : moods[_selectedMoodIndex.clamp(0, moods.length - 1)];

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppTheme.pageHorizontalPadding,
        10,
        AppTheme.pageHorizontalPadding,
        28,
      ),
      children: [
        // 1) Ruh Hâline Göre Tek Merkezli Rehber (eski 3 ayrı yerdeki tekrar yalnızca burada!)
        if (moods.isNotEmpty && activeMood != null) ...[
          AppSectionHeader(
            title: l10n.t('reflectionMoodHeading'),
            subtitle: l10n.t('reflectionMoodSubtitle'),
          ),
          const SizedBox(height: AppTheme.cardGap),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List<Widget>.generate(moods.length, (int i) {
              return AppPillChip(
                key: ValueKey<String>('reflection_mood_$i'),
                label: RemoteSyncService.pickLocalized(
                  moods[i]['label'],
                  lang.code,
                ),
                selected: _selectedMoodIndex == i,
                onTap: () => setState(() => _selectedMoodIndex = i),
              );
            }),
          ),
          const SizedBox(height: AppTheme.cardGap),
          Builder(
            builder: (BuildContext context) {
              final String mArabic =
                  (activeMood['verse_arabic'] ?? '').toString();
              final String mVerse = RemoteSyncService.pickLocalized(
                activeMood['verse'] ?? activeMood['verse_tr'],
                lang.code,
              );
              final String mRef = (activeMood['verse_ref'] ?? '').toString();
              final String mDua = RemoteSyncService.pickLocalized(
                activeMood['dua'] ?? activeMood['dua_tr'],
                lang.code,
              );
              final KissaStory? story = _findStory(
                activeMood['kissa_id']?.toString(),
                lang.code,
              );
              final String moodLabel = RemoteSyncService.pickLocalized(
                activeMood['label'],
                lang.code,
              );

              return AppStandardCard(
                padding: const EdgeInsets.all(18),
                borderRadius: 22,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            moodLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: isDark
                                  ? AppColors.sageHighlight
                                  : AppColors.sagePrimary,
                            ),
                          ),
                        ),
                        QuickShareIconButton(
                          key: const ValueKey<String>('mood_quick_share_icon'),
                          size: 34,
                          iconSize: 17,
                          compact: true,
                          payload: QuickSharePayload(
                            categoryLabel: moodLabel,
                            title: moodLabel,
                            body: '“$mVerse”\n\n${l10n.t('duaLabel')}: $mDua',
                            arabicText: mArabic.isEmpty ? null : mArabic,
                            sourceRef: mRef,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (mArabic.isNotEmpty) ...[
                      Text(
                        mArabic,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: AppTheme.arabicScriptStyle(
                          fontSize: 22,
                          height: 1.85,
                          color: isDark
                              ? AppColors.darkInkText
                              : AppColors.inkText,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Text('“$mVerse”', style: theme.textTheme.bodyLarge),
                    if (mRef.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        mRef,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: isDark
                              ? AppColors.sageHighlight
                              : AppColors.sagePrimary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSoftSurface
                            : AppColors.lightSoftSurface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '${l10n.t('duaLabel')}: $mDua',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    if (story != null) ...[
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => KissaReaderScreen(story: story),
                            ),
                          );
                        },
                        icon: const Icon(Icons.auto_stories_outlined, size: 18),
                        label: Text(
                          l10n.t('readRecommendedKissa'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: AppTheme.sectionGapLarge),
        ],

        // 2) Günün Manevi Destesi (Ayet · Hadis · Dua + Kopyala / Kaydet / PNG Stüdyo)
        AppSectionHeader(
          title: l10n.t('reflectionTitle'),
          subtitle: l10n.t('reflectionSubtitle'),
        ),
        const SizedBox(height: AppTheme.cardGap),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List<Widget>.generate(deckTabs.length, (int i) {
            return AppPillChip(
              key: ValueKey<String>('deck_tab_$i'),
              label: deckTabs[i].label,
              selected: _deckIndex == i,
              onTap: () => setState(() => _deckIndex = i),
            );
          }),
        ),
        const SizedBox(height: AppTheme.cardGap),
        AppStandardCard(
          padding: const EdgeInsets.all(18),
          borderRadius: 22,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      itemTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(width: 8),
                  QuickShareIconButton(
                    key: const ValueKey<String>('deck_quick_share_icon'),
                    size: 36,
                    iconSize: 18,
                    payload: QuickSharePayload(
                      categoryLabel: deckTabs[_deckIndex].label,
                      title: itemTitle,
                      body: itemBody,
                      arabicText: itemArabic.isEmpty ? null : itemArabic,
                      sourceRef: itemRef,
                    ),
                  ),
                ],
              ),
              if (itemArabic.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  itemArabic,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: AppTheme.arabicScriptStyle(
                    fontSize: 24,
                    height: 1.85,
                    color: isDark ? AppColors.darkInkText : AppColors.inkText,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(itemBody, style: theme.textTheme.bodyLarge),
              if (itemRef.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  itemRef,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: isDark
                        ? AppColors.sageHighlight
                        : AppColors.sagePrimary,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final String text = '$itemTitle\n\n$itemBody\n— $itemRef';
                      await ref
                          .read(contentShareServiceProvider)
                          .copyText(text);
                      if (!context.mounted) return;
                      showAppSnackBar(context, l10n.t('copied'));
                    },
                    icon: const Icon(Icons.copy_rounded, size: 17),
                    label: Text(l10n.t('copy')),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      ref
                          .read(favoritesControllerProvider.notifier)
                          .toggleFavorite(
                            itemId: itemId,
                            itemType: activeFavType,
                            title: itemTitle,
                            body: itemBody,
                            sourceRef: itemRef,
                          );
                    },
                    icon: Icon(
                      isSaved
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      size: 17,
                    ),
                    label: Text(isSaved ? l10n.t('saved') : l10n.t('save')),
                  ),
                  FilledButton.icon(
                    key: const ValueKey<String>('deck_open_png_studio'),
                    onPressed: () {
                      ShareCardStudioSheet.open(
                        context,
                        categoryLabel: deckTabs[_deckIndex].label,
                        title: itemTitle,
                        body: itemBody,
                        arabicText: itemArabic.isEmpty ? null : itemArabic,
                        sourceRef: itemRef,
                      );
                    },
                    icon: const AppSvgIcon(
                      AppSvgIconName.share,
                      size: 16,
                      onGradient: true,
                    ),
                    label: Text(l10n.t('sharePng')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
