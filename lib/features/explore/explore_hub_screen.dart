import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/services/remote_sync_service.dart';
import '../../core/sharing/share_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/time/clock_provider.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../core/widgets/share_card_studio.dart';
import '../favorites/favorites_provider.dart';
import '../kissa/kissa_library_screen.dart';
import '../surahs/surah_list_screen.dart';

/// `Keşfet` alt sekme indeksi: 0 = Kıssalar · 1 = Kur'an-ı Kerim · 2 = Tefekkür & Hâl.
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

/// Faz 1 — `Keşfet` Sekmesi: `[ Kıssalar | Kur'an-ı Kerim | Tefekkür & Hâl ]`.
class ExploreHubScreen extends ConsumerWidget {
  const ExploreHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final int subTab = ref.watch(exploreSubTabProvider);
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));

    return Column(
      key: const ValueKey<String>('explore_hub_screen'),
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTheme.pageHorizontalPadding,
            8,
            AppTheme.pageHorizontalPadding,
            8,
          ),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              key: const ValueKey<String>('explore_segmented'),
              showSelectedIcon: false,
              segments: <ButtonSegment<int>>[
                ButtonSegment<int>(
                  value: 0,
                  label: FittedBox(
                    key: const ValueKey<String>('explore_tab_kissa'),
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.t('exploreKissalar'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                ButtonSegment<int>(
                  value: 1,
                  label: FittedBox(
                    key: const ValueKey<String>('explore_tab_quran'),
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.t('exploreQuran'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                ButtonSegment<int>(
                  value: 2,
                  label: FittedBox(
                    key: const ValueKey<String>('explore_tab_reflection'),
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.t('exploreReflection'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
              selected: <int>{subTab},
              onSelectionChanged: (Set<int> s) =>
                  ref.read(exploreSubTabProvider.notifier).select(s.first),
            ),
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: subTab,
            children: const <Widget>[
              KissaLibraryScreen(key: ValueKey<String>('explore_view_kissa')),
              SurahListScreen(key: ValueKey<String>('explore_view_quran')),
              _ReflectionMoodTab(
                key: ValueKey<String>('explore_view_reflection'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// `Tefekkür & Hâl` alt sekmesi:
/// - Günün Manevi Destesi (Ayet · Hadis · Dua + Kopyala / Kaydet / PNG Paylaşım Stüdyosu)
/// - Genişletilmiş Ruh Hâli Rehberi (`mood_guide` + önerilen kıssaya doğrudan geçiş)
class _ReflectionMoodTab extends ConsumerStatefulWidget {
  const _ReflectionMoodTab({super.key});

  @override
  ConsumerState<_ReflectionMoodTab> createState() => _ReflectionMoodTabState();
}

class _ReflectionMoodTabState extends ConsumerState<_ReflectionMoodTab> {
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
        8,
        AppTheme.pageHorizontalPadding,
        24,
      ),
      children: [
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                itemTitle,
                style: theme.textTheme.titleLarge,
              ),
              if (itemArabic.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  itemArabic,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: AppTheme.arabicScriptStyle(
                    fontSize: 25,
                    height: 1.9,
                    color: isDark
                        ? AppColors.darkInkText
                        : AppColors.lapisPrimary,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                itemBody,
                style: theme.textTheme.bodyLarge,
              ),
              if (itemRef.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  itemRef,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: isDark
                        ? AppColors.matteBrassDark
                        : AppColors.champagneGoldDeep,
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
                      await ref.read(contentShareServiceProvider).copyText(text);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(content: Text(l10n.t('copied'))),
                        );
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
                    style: FilledButton.styleFrom(
                      backgroundColor: isDark
                          ? AppColors.aegeanPetrolDark
                          : AppColors.aegeanPetrol,
                      foregroundColor: AppColors.cardSurface,
                    ),
                    icon: const Icon(Icons.ios_share_rounded, size: 17),
                    label: Text(l10n.t('sharePng')),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (moods.isNotEmpty && activeMood != null) ...[
          const SizedBox(height: AppTheme.sectionGapLarge),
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
              return AppStandardCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (mArabic.isNotEmpty) ...[
                      Text(
                        mArabic,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: AppTheme.arabicScriptStyle(
                          fontSize: 23,
                          height: 1.9,
                          color: isDark
                              ? AppColors.darkInkText
                              : AppColors.lapisPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Text(
                      '“$mVerse”',
                      style: theme.textTheme.bodyLarge,
                    ),
                    if (mRef.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        mRef,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: isDark
                              ? AppColors.matteBrassDark
                              : AppColors.champagneGoldDeep,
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
        ],
      ],
    );
  }
}
