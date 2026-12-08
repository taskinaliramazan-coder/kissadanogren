import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/games/quiz_shuffle_engine.dart';
import '../../../core/l10n/app_l10n.dart';
import '../../../core/services/content_repository.dart';
import '../../../core/services/remote_sync_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_svg_icons.dart';
import '../../../core/widgets/app_ui_components.dart';
import '../../../core/widgets/ornate_headers.dart';
import '../../favorites/favorites_provider.dart';
import '../../home_vakit/goodness_garden_provider.dart';
import '../../library/ilim_kutuphanesi_screen.dart';

@immutable
class IlmihalCardItem {
  const IlmihalCardItem({
    required this.title,
    required this.body,
    required this.dailyTip,
    required this.source,
  });

  final String title;
  final String body;
  final String dailyTip;
  final String source;

  factory IlmihalCardItem.fromDynamic(Object? raw, {required String fallbackSource}) {
    if (raw is Map<String, dynamic>) {
      return IlmihalCardItem(
        title: (raw['title'] ?? '').toString(),
        body: (raw['body'] ?? '').toString(),
        dailyTip: (raw['daily_tip'] ?? raw['tip'] ?? '').toString(),
        source: (raw['source'] ?? fallbackSource).toString(),
      );
    }
    final String text = (raw ?? '').toString().trim();
    final int colonIdx = text.indexOf(':');
    if (colonIdx > 0 && colonIdx < 42) {
      return IlmihalCardItem(
        title: text.substring(0, colonIdx).trim(),
        body: text.substring(colonIdx + 1).trim(),
        dailyTip:
            'Bu bilgiyi gün içinde bir dua veya davranışla hayata geçirerek pekiştirebilirsin.',
        source: fallbackSource,
      );
    }
    return IlmihalCardItem(
      title: 'Temel İlmihal Bilgisi',
      body: text,
      dailyTip:
          'Öğrendiğin bu esası sevdiklerinle paylaşarak kalıcı hâle getirebilirsin.',
      source: fallbackSource,
    );
  }
}

@immutable
class IlmihalQuestion {
  const IlmihalQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.note,
  });

  final String question;
  final List<String> options;
  final int correctIndex;
  final String note;

  factory IlmihalQuestion.fromJson(Map<String, dynamic> json) {
    return IlmihalQuestion(
      question: (json['question'] ?? '').toString(),
      options: (json['options'] as List<dynamic>? ?? const <dynamic>[])
          .map((Object? e) => e.toString())
          .toList(),
      correctIndex: (json['correct_index'] as num?)?.toInt() ?? 0,
      note: (json['note'] ?? '').toString(),
    );
  }
}

@immutable
class IlmihalUnit {
  const IlmihalUnit({
    required this.id,
    required this.title,
    required this.source,
    required this.cards,
    required this.quiz,
    this.cardItems = const <IlmihalCardItem>[],
    this.relatedConcepts = const <String>[],
  });

  final String id;
  final String title;
  final String source;
  final List<String> cards;
  final List<IlmihalCardItem> cardItems;
  final List<IlmihalQuestion> quiz;
  final List<String> relatedConcepts;

  List<IlmihalCardItem> get resolvedCards {
    if (cardItems.isNotEmpty) return cardItems;
    return cards
        .map(
          (String c) => IlmihalCardItem.fromDynamic(c, fallbackSource: source),
        )
        .toList();
  }

  factory IlmihalUnit.fromJson(Map<String, dynamic> json) {
    final String src = (json['source'] ?? 'Diyanet İslam İlmihali').toString();
    final List<dynamic> rawCards =
        json['cards'] as List<dynamic>? ?? const <dynamic>[];
    final List<IlmihalCardItem> structured = rawCards
        .map((Object? e) => IlmihalCardItem.fromDynamic(e, fallbackSource: src))
        .toList();
    return IlmihalUnit(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      source: src,
      cards: structured
          .map((IlmihalCardItem c) => '${c.title}: ${c.body}')
          .toList(),
      cardItems: structured,
      quiz: (json['quiz'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map(IlmihalQuestion.fromJson)
          .toList(),
      relatedConcepts:
          (json['related_concepts'] as List<dynamic>? ?? const <dynamic>[])
              .map((Object? e) => e.toString().trim())
              .where((String s) => s.isNotEmpty)
              .toList(),
    );
  }
}

const List<IlmihalUnit> _kBuiltInUnits = <IlmihalUnit>[
  IlmihalUnit(
    id: 'iman_sartlari',
    title: 'İmanın 6 Şartı',
    source: 'Diyanet İslam İlmihali; Sahîh-i Müslim, Îmân, 1',
    cards: <String>[
      "1. Allah'a iman: Kâinatın tek yaratıcısı ve sahibi Yüce Allah'a inanmak.",
      '2. Meleklere iman: Nurdan yaratılmış, emirlere tam itaat eden meleklere inanmak.',
      "3. Kitaplara iman: Tevrat, Zebur, İncil ve son kitap Kur'an-ı Kerim'e inanmak.",
      "4. Peygamberlere iman: Hz. Âdem'den Hz. Muhammed'e (s.a.v.) tüm elçilere inanmak.",
      '5. Ahiret gününe iman: Dirilişe ve hesap gününe inanmak.',
      "6. Kadere iman: Hayır ve şerrin Allah'ın ilmi ve takdiriyle gerçekleştiğine inanmak.",
    ],
    quiz: <IlmihalQuestion>[
      IlmihalQuestion(
        question: 'İmanın şartları kaç tanedir?',
        options: <String>['5', '6', '7'],
        correctIndex: 1,
        note: 'Cibrîl hadisinde bildirildiği üzere imanın 6 şartı vardır.',
      ),
    ],
  ),
  IlmihalUnit(
    id: 'islam_sartlari',
    title: "İslam'ın 5 Şartı",
    source: 'Sahîh-i Buhârî, Îmân, 2; Diyanet Temel Dini Bilgiler',
    cards: <String>[
      '1. Kelime-i Şehadet getirmek.',
      '2. Beş vakit namaz kılmak.',
      '3. Zekât vermek (%2,5).',
      '4. Ramazan ayında oruç tutmak.',
      '5. Gücü yetenlerin ömürde bir kez hacca gitmesi.',
    ],
    quiz: <IlmihalQuestion>[
      IlmihalQuestion(
        question: 'Günde kaç vakit farz namaz vardır?',
        options: <String>['3', '5', '6'],
        correctIndex: 1,
        note: 'Sabah, Öğle, İkindi, Akşam ve Yatsı olmak üzere 5 vakittir.',
      ),
    ],
  ),
];

const List<ModuleAccent> _kUnitAccents = <ModuleAccent>[
  AppColors.accentDays,
  AppColors.accentQuran,
  AppColors.accentKissa,
  AppColors.accentGames,
  AppColors.accentAlarm,
  AppColors.accentQibla,
];

/// Hayalet / şeffaf katman izini tamamen önleyen tam opak yatay geçiş rotası.
Route<T> _opaqueSlideRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    opaque: true,
    transitionDuration: const Duration(milliseconds: 240),
    reverseTransitionDuration: const Duration(milliseconds: 210),
    pageBuilder: (
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
    ) =>
        page,
    transitionsBuilder: (
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
      Widget child,
    ) {
      final bool isRtl = Directionality.of(context) == TextDirection.rtl;
      final Offset begin = Offset(isRtl ? -1.0 : 1.0, 0.0);
      final Animation<Offset> offset = Tween<Offset>(
        begin: begin,
        end: Offset.zero,
      ).animate(
        CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
      );
      return SlideTransition(
        position: offset,
        child: ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: child,
        ),
      );
    },
  );
}

/// Dinimi Öğreniyorum — İki Aşamalı Pedagojik İlmihal Akademisi:
/// 1) Önce tek tek ilerleyen Bilgi Kartları (sorular gizli!)
/// 2) Sonra ayrı Pekiştirme Testi ekranı (opak geçişli, yüksek kontrastlı butonlar!)
class DinimiOgreniyorumScreen extends ConsumerStatefulWidget {
  const DinimiOgreniyorumScreen({super.key});

  @override
  ConsumerState<DinimiOgreniyorumScreen> createState() =>
      _DinimiOgreniyorumScreenState();
}

class _DinimiOgreniyorumScreenState
    extends ConsumerState<DinimiOgreniyorumScreen> {
  static const String _prefKey = 'dinimi_completed_v1';

  List<IlmihalUnit> _units = _kBuiltInUnits;
  Set<String> _completedUnitIds = <String>{};

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    try {
      List<IlmihalUnit> parsed = const <IlmihalUnit>[];
      try {
        final ByteData bytes =
            await rootBundle.load('assets/data/library/akademi.json');
        final String akademiRaw = utf8.decode(
          bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
          allowMalformed: true,
        );
        final Object? decoded = jsonDecode(akademiRaw);
        if (decoded is Map<String, dynamic>) {
          parsed =
              (decoded['modules'] as List<dynamic>? ?? const <dynamic>[])
                  .whereType<Map<String, dynamic>>()
                  .map(IlmihalUnit.fromJson)
                  .toList();
        }
      } catch (_) {}

      if (parsed.isEmpty) {
        final Map<String, dynamic> raw = await ref
            .read(remoteSyncServiceProvider)
            .loadModuleJson(RemoteModuleKey.gamesData);
        parsed =
            (raw['dinimi_ogreniyorum'] as List<dynamic>? ?? const <dynamic>[])
                .whereType<Map<String, dynamic>>()
                .map(IlmihalUnit.fromJson)
                .toList();
      }

      Set<String> completed = <String>{};
      try {
        final String? saved =
            await ref.read(appDatabaseProvider).getPreference(_prefKey);
        if (saved != null && saved.isNotEmpty) {
          final Object? d = jsonDecode(saved);
          if (d is List) completed = d.map((Object? e) => e.toString()).toSet();
        }
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        if (parsed.isNotEmpty) _units = parsed;
        _completedUnitIds = completed;
      });
    } catch (_) {}
  }

  Future<void> _markCompleted(String unitId, AppL10n l10n) async {
    final bool isFirstTime = !_completedUnitIds.contains(unitId);
    setState(() {
      _completedUnitIds = Set<String>.from(_completedUnitIds)..add(unitId);
    });
    try {
      await ref
          .read(appDatabaseProvider)
          .upsertPreference(_prefKey, jsonEncode(_completedUnitIds.toList()));
    } catch (_) {}
    if (isFirstTime) {
      await ref.read(goodnessGardenProvider.notifier).awardWaterDrop(
            drops: 1,
            reason: l10n.t('moduleDinimiTitle'),
            uniqueKey: 'ilmihal_$unitId',
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: Text(l10n.t('moduleDinimiTitle'))),
      body: SafeArea(
        child: ListView(
          key: const ValueKey<String>('dinimi_ogreniyorum_screen'),
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 28),
          children: [
            SemseBrassHeader(
              title: l10n.t('ilmihalAcademyTitle'),
              subtitle:
                  '${_completedUnitIds.length} / ${_units.length} ${l10n.t('ilmihalUnitsProgressSuffix')}',
            ),
            const SizedBox(height: 14),
            for (int i = 0; i < _units.length; i++)
              Builder(
                builder: (_) {
                  final IlmihalUnit unit = _units[i];
                  final ModuleAccent acc =
                      _kUnitAccents[i % _kUnitAccents.length];
                  final Color fg = acc.foreground(brightness);
                  final Color tint = acc.tint(brightness);
                  final bool done = _completedUnitIds.contains(unit.id);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 11),
                    child: AppStandardCard(
                      key: ValueKey<String>('ilmihal_unit_${unit.id}'),
                      padding: const EdgeInsets.all(14),
                      borderColor: done
                          ? AppColors.success.withValues(alpha: 0.50)
                          : fg.withValues(alpha: 0.28),
                      onTap: () async {
                        final bool? passed =
                            await Navigator.of(context).push<bool>(
                          _opaqueSlideRoute<bool>(
                            _IlmihalStudyCardsScreen(
                              unit: unit,
                              accent: acc,
                            ),
                          ),
                        );
                        if (passed == true && mounted) {
                          await _markCompleted(unit.id, l10n);
                        }
                      },
                      child: Row(
                        children: [
                          AppIconBadge(
                            foreground: done ? Colors.white : fg,
                            background: done ? AppColors.success : tint,
                            size: 46,
                            borderRadius: 14,
                            child: Icon(
                              done
                                  ? Icons.verified_rounded
                                  : Icons.style_rounded,
                              color: done ? Colors.white : fg,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  unit.title,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontFamily: AppTheme.displayFontFamily,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${unit.cards.length} ${l10n.t('ilmihalStepCardsLabel')}  →  ${unit.quiz.length} ${l10n.t('ilmihalStepQuizLabel')}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: fg,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, color: fg),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// AŞAMA 1 — Bilgi Kartları (Sorular burada KESİNLİKLE gösterilmez!).
class _IlmihalStudyCardsScreen extends ConsumerStatefulWidget {
  const _IlmihalStudyCardsScreen({
    required this.unit,
    required this.accent,
  });

  final IlmihalUnit unit;
  final ModuleAccent accent;

  @override
  ConsumerState<_IlmihalStudyCardsScreen> createState() =>
      _IlmihalStudyCardsScreenState();
}

class _IlmihalStudyCardsScreenState
    extends ConsumerState<_IlmihalStudyCardsScreen> {
  late final PageController _pageController;
  int _cardIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.94);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _goToPage(int index) async {
    if (_pageController.hasClients) {
      await _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    } else {
      setState(() => _cardIndex = index);
    }
  }

  Future<void> _startQuiz() async {
    final bool? passed = await Navigator.of(context).push<bool>(
      _opaqueSlideRoute<bool>(
        _IlmihalQuizScreen(
          unit: widget.unit,
          accent: widget.accent,
        ),
      ),
    );
    if (passed == true && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final AppColorTokens tokens = AppColorTokens.of(context);
    final Color fg = widget.accent.foreground(brightness);
    final Color tint = widget.accent.tint(brightness);
    final List<IlmihalCardItem> deck = widget.unit.resolvedCards;
    final int total = deck.length;
    final bool isLast = total == 0 || _cardIndex >= total - 1;
    final FavoritesState favState = ref.watch(favoritesControllerProvider);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(widget.unit.title),
        actions: [
          if (widget.unit.quiz.isNotEmpty)
            TextButton(
              key: const ValueKey<String>('ilmihal_skip_to_quiz_btn'),
              onPressed: _startQuiz,
              child: Text(
                l10n.t('ilmihalSkipToQuiz'),
                style: TextStyle(color: fg, fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          key: const ValueKey<String>('ilmihal_study_stage'),
          padding: const EdgeInsetsDirectional.fromSTEB(0, 10, 0, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Üst ilerleme çubuğu + konu rozeti
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: tint,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const AppSvgIcon(
                                AppSvgIconName.bookStar,
                                size: 15,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                l10n.t('ilmihalStage1Header'),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: fg,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${_cardIndex + 1} / $total',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: tokens.textSecondary,
                            fontWeight: FontWeight.w800,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          end: total > 0 ? (_cardIndex + 1) / total : 1.0,
                        ),
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        builder: (_, double val, _) => LinearProgressIndicator(
                          value: val,
                          minHeight: 6,
                          color: tokens.accentStart,
                          backgroundColor: tokens.surfaceElevated,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Ortada kaydırılabilir editoryal bilgi kartı destesi (`PageView`)
              Expanded(
                child: PageView.builder(
                  key: const ValueKey<String>('ilmihal_editorial_deck'),
                  controller: _pageController,
                  itemCount: total,
                  onPageChanged: (int idx) {
                    HapticFeedback.selectionClick();
                    setState(() => _cardIndex = idx);
                  },
                  itemBuilder: (BuildContext context, int idx) {
                    final IlmihalCardItem card = deck[idx];
                    final String favId = 'akademi_${widget.unit.id}_$idx';
                    final bool isSaved =
                        favState.contains(favId, FavoriteItemType.akademi);

                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      child: AppStandardCard(
                        key: ValueKey<String>(
                          'ilmihal_study_card_${widget.unit.id}_$idx',
                        ),
                        borderRadius: 24,
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: tokens.accentStart
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  alignment: Alignment.center,
                                  child: const AppSvgIcon(
                                    AppSvgIconName.libIlmihal,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tokens.surfaceElevated,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    '#${idx + 1}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: tokens.accentStart,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: AppTheme.tabularFigures,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                IconButton(
                                  key: ValueKey<String>(
                                    'ilmihal_bookmark_${widget.unit.id}_$idx',
                                  ),
                                  tooltip: l10n.t('favoritesTitle'),
                                  onPressed: () async {
                                    HapticFeedback.lightImpact();
                                    await ref
                                        .read(
                                          favoritesControllerProvider.notifier,
                                        )
                                        .toggleFavorite(
                                          itemId: favId,
                                          itemType: FavoriteItemType.akademi,
                                          title:
                                              '${widget.unit.title} · ${card.title}',
                                          body: card.body,
                                          sourceRef: card.source,
                                        );
                                    if (!context.mounted) return;
                                    showAppSnackBar(
                                      context,
                                      isSaved
                                          ? l10n.t('ilmihalRemovedToast')
                                          : l10n.t('ilmihalSavedToast'),
                                      isSuccess: !isSaved,
                                    );
                                  },
                                  icon: Icon(
                                    isSaved
                                        ? Icons.bookmark_rounded
                                        : Icons.bookmark_border_rounded,
                                    color: isSaved
                                        ? tokens.accentStart
                                        : tokens.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Expanded(
                              child: SingleChildScrollView(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      card.title,
                                      style: theme.textTheme.headlineSmall
                                          ?.copyWith(
                                        fontSize: 21,
                                        fontWeight: FontWeight.w800,
                                        height: 1.25,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      card.body,
                                      style: theme.textTheme.bodyLarge?.copyWith(
                                        fontSize: 16,
                                        height: 1.62,
                                        color: tokens.textPrimary,
                                      ),
                                    ),
                                    if (card.dailyTip.isNotEmpty) ...[
                                      const SizedBox(height: 16),
                                      Container(
                                        padding: const EdgeInsets.all(13),
                                        decoration: BoxDecoration(
                                          color: tokens.surfaceElevated,
                                          borderRadius:
                                              BorderRadius.circular(15),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Icon(
                                                  Icons.lightbulb_outline_rounded,
                                                  size: 15,
                                                  color: tokens.accentStart,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  l10n.t(
                                                    'ilmihalDailyTipTitle',
                                                  ),
                                                  style: theme
                                                      .textTheme.labelMedium
                                                      ?.copyWith(
                                                    color: tokens.accentStart,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              card.dailyTip,
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                color: tokens.textPrimary,
                                                height: 1.44,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            // Kaynak rozeti
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.accentStart
                                    .withValues(alpha: 0.11),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.verified_outlined,
                                    size: 14,
                                    color: tokens.accentStart,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      '${l10n.t('ilmihalSourcePrefix')}: ${card.source}',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: tokens.accentStart,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            // İlmihal ve İslami Sözlük Çapraz Bağlantıları
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                AppPillChip(
                                  key: const ValueKey<String>(
                                    'akademi_link_ilmihal',
                                  ),
                                  label: l10n.t('akademiOpenIlmihalLink'),
                                  leadingIcon: Icons.menu_book_outlined,
                                  selected: false,
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => LibraryModuleReaderScreen(
                                        title: l10n.t('libModIlmihalTitle'),
                                        subtitle: l10n.t('libModIlmihalSub'),
                                        icon: AppSvgIconName.libIlmihal,
                                        moduleKey:
                                            ContentModuleKey.libraryIlmihalFikih,
                                      ),
                                    ),
                                  ),
                                ),
                                AppPillChip(
                                  key: const ValueKey<String>(
                                    'akademi_link_sozluk',
                                  ),
                                  label: l10n.t('akademiOpenSozlukLink'),
                                  leadingIcon: Icons.auto_stories_outlined,
                                  selected: false,
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => LibraryModuleReaderScreen(
                                        title: l10n.t('libModKavramTitle'),
                                        subtitle: l10n.t('libModKavramSub'),
                                        icon: AppSvgIconName.libKavram,
                                        moduleKey:
                                            ContentModuleKey.libraryKavramlar,
                                        initialArticleId:
                                            widget.unit.relatedConcepts.isNotEmpty
                                                ? widget
                                                    .unit.relatedConcepts.first
                                                : null,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),

              // Alt Önceki / Sonraki ve Teste Geç butonları
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    if (_cardIndex > 0) ...[
                      OutlinedButton.icon(
                        onPressed: () => _goToPage(_cardIndex - 1),
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        label: Text(l10n.t('ilmihalPrevBtn')),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: FilledButton.icon(
                        key: ValueKey<String>(
                          isLast
                              ? 'ilmihal_start_quiz_btn'
                              : 'ilmihal_next_card_btn',
                        ),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 50),
                        ),
                        onPressed: isLast
                            ? (widget.unit.quiz.isEmpty
                                ? () => Navigator.of(context).pop(true)
                                : _startQuiz)
                            : () {
                                HapticFeedback.selectionClick();
                                _goToPage(_cardIndex + 1);
                              },
                        icon: Icon(
                          isLast
                              ? Icons.quiz_rounded
                              : Icons.arrow_forward_rounded,
                          size: 18,
                        ),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            isLast
                                ? l10n.t('ilmihalFinishCardsBtn')
                                : l10n.t('ilmihalNextCardBtn'),
                            maxLines: 1,
                          ),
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
    );
  }
}

/// AŞAMA 2 — Ayrı Pekiştirme Testi:
/// Opak zemin + örtüşmesiz soru geçişi + soluklaşmayan yüksek kontrastlı aksiyon butonları!
class _IlmihalQuizScreen extends ConsumerStatefulWidget {
  const _IlmihalQuizScreen({
    required this.unit,
    required this.accent,
  });

  final IlmihalUnit unit;
  final ModuleAccent accent;

  @override
  ConsumerState<_IlmihalQuizScreen> createState() => _IlmihalQuizScreenState();
}

class _IlmihalQuizScreenState extends ConsumerState<_IlmihalQuizScreen> {
  late final List<ShuffledQuizItem<IlmihalQuestion>> _shuffledQuiz;
  int _qIdx = 0;
  final Map<int, int> _answers = <int, int>{};

  @override
  void initState() {
    super.initState();
    _shuffledQuiz = QuizShuffleEngine.instance.prepareSession<IlmihalQuestion>(
      poolKey: 'akademi_unit_${widget.unit.id}',
      items: widget.unit.quiz,
      idOf: (IlmihalQuestion q) => '${widget.unit.id}_${q.question}',
      optionsOf: (IlmihalQuestion q) => q.options,
      correctIndexOf: (IlmihalQuestion q) => q.correctIndex,
      recordAsSeen: false,
    );
  }

  bool get _allCorrect {
    for (int i = 0; i < _shuffledQuiz.length; i++) {
      if (_answers[i] != _shuffledQuiz[i].correctIndex) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n(ref.watch(appLanguageProvider));
    final ThemeData theme = Theme.of(context);
    final Brightness brightness = theme.brightness;
    final bool isDark = brightness == Brightness.dark;
    final Color fg = widget.accent.foreground(brightness);
    final Color tint = widget.accent.tint(brightness);
    final Color petrol =
        isDark ? AppColors.aegeanPetrolDark : AppColors.aegeanPetrol;
    final Color disabledBg =
        isDark ? const Color(0xFF23323C) : const Color(0xFFDCE5E3);
    final Color disabledFg = isDark
        ? AppColors.darkInkText.withValues(alpha: 0.88)
        : AppColors.inkText.withValues(alpha: 0.82);

    final ShuffledQuizItem<IlmihalQuestion> shuffled = _shuffledQuiz[_qIdx];
    final IlmihalQuestion q = IlmihalQuestion(
      question: shuffled.original.question,
      options: shuffled.options,
      correctIndex: shuffled.correctIndex,
      note: shuffled.original.note,
    );
    final int? picked = _answers[_qIdx];
    final bool isLastQ = _qIdx >= _shuffledQuiz.length - 1;
    final bool allAnswered = _answers.length >= _shuffledQuiz.length;
    int? firstWrongIndex;
    for (int i = 0; i < _shuffledQuiz.length; i++) {
      if (_answers.containsKey(i) &&
          _answers[i] != _shuffledQuiz[i].correctIndex) {
        firstWrongIndex = i;
        break;
      }
    }
    final int correctSoFar = _shuffledQuiz
        .asMap()
        .entries
        .where((e) => _answers[e.key] == e.value.correctIndex)
        .length;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('${widget.unit.title} · ${l10n.t('ilmihalTestTitleSuffix')}'),
      ),
      body: SafeArea(
        child: ListView(
          key: const ValueKey<String>('ilmihal_quiz_stage'),
          padding: const EdgeInsetsDirectional.fromSTEB(18, 12, 18, 28),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: fg.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  Icon(Icons.quiz_rounded, size: 17, color: fg),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${l10n.t('ilmihalStage2Header')} ${_qIdx + 1} / ${widget.unit.quiz.length}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '${l10n.t('ilmihalCorrectCountLabel')}: $correctSoFar',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: isDark ? AppColors.successDark : AppColors.success,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(
                  end: (_qIdx + 1) / widget.unit.quiz.length,
                ),
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                builder: (_, double val, _) => LinearProgressIndicator(
                  value: val,
                  minHeight: 6,
                  color: petrol,
                  backgroundColor: tint,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Tam opak, örtüşmesiz soru kartı (hayalet iz sıfır!)
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: const Interval(
                0.55,
                1.0,
                curve: Curves.easeOutCubic,
              ),
              switchOutCurve: const Interval(
                0.55,
                1.0,
                curve: Curves.easeInCubic,
              ),
              layoutBuilder:
                  (Widget? currentChild, List<Widget> previousChildren) {
                return Stack(
                  alignment: Alignment.topCenter,
                  children: <Widget>[
                    ...previousChildren,
                    ?currentChild,
                  ],
                );
              },
              transitionBuilder:
                  (Widget child, Animation<double> animation) {
                return AnimatedBuilder(
                  animation: animation,
                  child: child,
                  builder: (_, Widget? c) {
                    if (animation.value <= 0.01) {
                      return const SizedBox.shrink();
                    }
                    return ColoredBox(
                      color: theme.scaffoldBackgroundColor,
                      child: Opacity(
                        opacity: animation.value.clamp(0.0, 1.0),
                        child: c,
                      ),
                    );
                  },
                );
              },
              child: AppStandardCard(
                key: ValueKey<String>('ilmihal_quiz_card_${widget.unit.id}_$_qIdx'),
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      q.question,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontFamily: AppTheme.displayFontFamily,
                        height: 1.38,
                      ),
                    ),
                    const SizedBox(height: 16),
                    for (int oIdx = 0; oIdx < q.options.length; oIdx++)
                      Builder(
                        builder: (_) {
                          final bool chosen = picked == oIdx;
                          final bool isRight = oIdx == q.correctIndex;
                          final bool showRightHint =
                              picked != null && !chosen && isRight;

                          Color borderCol = theme.colorScheme.outline;
                          Color bgCol = isDark
                              ? AppColors.darkSoftSurface
                              : AppColors.lightSoftSurface;
                          Color textCol =
                              isDark ? AppColors.darkInkText : AppColors.inkText;
                          IconData? statusIcon;

                          if (chosen && isRight) {
                            bgCol = AppColors.success;
                            borderCol = AppColors.success;
                            textCol = Colors.white;
                            statusIcon = Icons.check_circle_rounded;
                          } else if (chosen && !isRight) {
                            bgCol = AppColors.error;
                            borderCol = AppColors.error;
                            textCol = Colors.white;
                            statusIcon = Icons.cancel_rounded;
                          } else if (showRightHint) {
                            bgCol = AppColors.success.withValues(alpha: 0.14);
                            borderCol = AppColors.success;
                            textCol = isDark
                                ? AppColors.successDark
                                : AppColors.success;
                            statusIcon = Icons.check_circle_outline_rounded;
                          }

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: AppTactileScale(
                              key: ValueKey<String>('ilmihal_q_${_qIdx}_$oIdx'),
                              borderRadius: 14,
                              onTap: () {
                                setState(() => _answers[_qIdx] = oIdx);
                                if (isRight) {
                                  HapticFeedback.mediumImpact();
                                  PlatformContentAudioService.playGameCorrect();
                                } else {
                                  HapticFeedback.lightImpact();
                                  PlatformContentAudioService.playGameWrong();
                                }
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 190),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 13,
                                ),
                                decoration: BoxDecoration(
                                  color: bgCol,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: borderCol,
                                    width: (chosen || showRightHint) ? 1.6 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 13,
                                      backgroundColor: chosen
                                          ? Colors.white.withValues(alpha: 0.22)
                                          : (isDark
                                              ? AppColors.nightCard
                                              : AppColors.cardSurface),
                                      child: Text(
                                        String.fromCharCode(65 + oIdx),
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: textCol,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        q.options[oIdx],
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                          color: textCol,
                                          fontWeight: (chosen || showRightHint)
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    if (statusIcon != null) ...[
                                      const SizedBox(width: 8),
                                      Icon(statusIcon, size: 20, color: textCol),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      child: picked == null
                          ? const SizedBox.shrink()
                          : Container(
                              margin: const EdgeInsets.only(top: 6),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: (picked == q.correctIndex
                                        ? AppColors.success
                                        : AppColors.error)
                                    .withValues(alpha: isDark ? 0.18 : 0.11),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: (picked == q.correctIndex
                                          ? AppColors.success
                                          : AppColors.error)
                                      .withValues(alpha: 0.42),
                                ),
                              ),
                              child: Text(
                                picked == q.correctIndex
                                    ? '${l10n.t('historyCorrectFeedback')} · ${q.note}'
                                    : '${l10n.t('ilmihalVerifyNotePrefix')}: ${q.note}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: isDark
                                      ? AppColors.darkInkText
                                      : AppColors.inkText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Yüksek kontrastlı, asla soluklaşmayan aksiyon butonları
            if (!isLastQ)
              FilledButton.icon(
                key: const ValueKey<String>('ilmihal_next_question_btn'),
                style: FilledButton.styleFrom(
                  backgroundColor: petrol,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: disabledBg,
                  disabledForegroundColor: disabledFg,
                  minimumSize: const Size(0, 50),
                ),
                onPressed: picked != null ? () => setState(() => _qIdx++) : null,
                icon: Icon(
                  picked != null
                      ? Icons.arrow_forward_rounded
                      : Icons.lock_outline_rounded,
                  size: 18,
                ),
                label: Text(l10n.t('ilmihalNextQuestionBtn')),
              )
            else ...[
              FilledButton.icon(
                key: const ValueKey<String>('ilmihal_complete_btn'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.sagePrimary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: disabledBg,
                  disabledForegroundColor: disabledFg,
                  minimumSize: const Size(0, 50),
                ),
                onPressed: _allCorrect
                    ? () => Navigator.of(context).pop(true)
                    : null,
                icon: Icon(
                  _allCorrect
                      ? Icons.verified_rounded
                      : Icons.lock_outline_rounded,
                  size: 18,
                ),
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _allCorrect
                        ? l10n.t('ilmihalCompleteUnitBtn')
                        : l10n.t('ilmihalAnswerAllToComplete'),
                    maxLines: 1,
                  ),
                ),
              ),
              if (allAnswered && !_allCorrect && firstWrongIndex != null) ...[
                const SizedBox(height: 10),
                FilledButton.icon(
                  key: const ValueKey<String>('ilmihal_retry_wrong_btn'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.slateBluePrimary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 48),
                  ),
                  onPressed: () {
                    final int target = firstWrongIndex!;
                    HapticFeedback.lightImpact();
                    setState(() {
                      _answers.remove(target);
                      _qIdx = target;
                    });
                  },
                  icon: const Icon(Icons.replay_rounded, size: 18),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.t('ilmihalRetryWrongBtn'),
                      maxLines: 1,
                    ),
                  ),
                ),
              ],
            ],
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const ValueKey<String>('ilmihal_back_to_cards_btn'),
              style: OutlinedButton.styleFrom(
                foregroundColor: isDark
                    ? AppColors.darkInkText
                    : AppColors.lapisPrimary,
                side: BorderSide(
                  color: isDark ? AppColors.darkLine : AppColors.lapisPrimary.withValues(alpha: 0.35),
                  width: 1.2,
                ),
                minimumSize: const Size(0, 48),
              ),
              onPressed: () => Navigator.of(context).pop(false),
              icon: const Icon(Icons.style_outlined, size: 18),
              label: Text(l10n.t('ilmihalBackToCardsBtn')),
            ),
          ],
        ),
      ),
    );
  }
}
